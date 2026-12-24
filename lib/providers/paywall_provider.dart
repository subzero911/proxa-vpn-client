import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/experimental/mutation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/config.dart';
import '../core/retry.dart';
import '../data/analytics.dart';
import '../data/api/api_client.dart';
import '../data/api/api_errors.dart';
import '../data/api/models/payment_models.dart';
import '../domain/payment_plans.dart';
import '../domain/subscription_state.dart';
import 'core_providers.dart';
import 'subscription_provider.dart';

part 'paywall_provider.g.dart';

/// Создание платежа и открытие страницы оплаты.
final purchaseMutation = Mutation<void>();

/// Повторное открытие страницы оплаты ожидающего платежа.
final reopenPaymentMutation = Mutation<void>();

/// После принятой оплаты ждёт продления подписки; результат — true, если подписка продлена.
final confirmPaymentMutation = Mutation<bool>();

/// «Проверить оплату»: обновляет подписку; результат — true, если подписка активна.
final checkSubscriptionMutation = Mutation<bool>();

typedef UrlLauncher = Future<bool> Function(Uri url);

/// Интервалы и лимиты опроса сервера; в тестах заменяются.
class PaymentPolling {
  const PaymentPolling({
    this.statusInterval = const Duration(seconds: 3),
    this.statusAttempts = 400,
    this.confirmInterval = const Duration(seconds: 2),
    this.confirmAttempts = 10,
  });

  /// Опрос статуса платежа: 400 раз по 3 с (20 минут) — с запасом больше срока жизни ссылки на оплату.
  final Duration statusInterval;
  final int statusAttempts;

  /// Ожидание продления подписки после принятой оплаты.
  final Duration confirmInterval;
  final int confirmAttempts;
}

@Riverpod(keepAlive: true)
PaymentPolling paymentPolling(Ref ref) => const PaymentPolling();

/// Открывает страницу оплаты в системном браузере: СБП и банковские приложения надёжнее работают там, чем во встроенной вкладке.
@Riverpod(keepAlive: true)
UrlLauncher urlLauncher(Ref ref) => (url) async {
  try {
    return await launchUrl(url, mode: LaunchMode.externalApplication);
  } on PlatformException {
    return false;
  }
};

/// Платёж, страница оплаты которого открыта в браузере.
class PaymentAttempt {
  const PaymentAttempt({required this.payment, this.plan, this.expiresBefore});

  final PaymentCreated payment;

  /// Тариф, из которого создан платёж.
  final PaymentPlan? plan;

  /// Срок подписки до оплаты: по его росту видно, что сервер продлил подписку.
  final DateTime? expiresBefore;
}

Map<String, Object?> _paymentProperties({String? paymentId, PaymentPlan? plan, String? errorType}) => {
  'payment_id': ?paymentId,
  if (plan != null) 'plan_key': plan.key,
  if (plan != null) 'plan_label': plan.label,
  if (plan != null) 'amount': plan.price,
  'error_type': ?errorType,
};

PaymentPlan? _planForPayment(Ref ref, String paymentId) {
  final attempt = ref.read(pendingPaymentProvider);
  if (attempt == null || attempt.payment.paymentId != paymentId) return null;
  return attempt.plan;
}

void _capturePaymentFinished(Ref ref, String paymentId, PaymentStatus status) {
  final event = switch (status) {
    PaymentStatus.succeeded => AnalyticsEvents.paymentSuccessful,
    PaymentStatus.canceled => AnalyticsEvents.paymentCanceled,
    PaymentStatus.refunded => AnalyticsEvents.paymentRefunded,
    PaymentStatus.pending => null,
  };
  if (event == null) return;
  ref
      .read(analyticsProvider)
      .capture(event, _paymentProperties(paymentId: paymentId, plan: _planForPayment(ref, paymentId)));
}

/// Ожидающий оплаты платёж; пока он задан, экран оплаты опрашивает его статус.
@Riverpod(keepAlive: true)
class PendingPayment extends _$PendingPayment {
  @override
  PaymentAttempt? build() => null;

  void begin(PaymentAttempt attempt) => state = attempt;

  void clear() => state = null;
}

/// Тарифы с сервера для экрана оплаты.
@Riverpod(keepAlive: true, retry: noRetry)
Future<List<PaymentPlan>> paymentPlans(Ref ref) async {
  final plans = await ref.watch(apiClientProvider).plans();
  return visiblePlans(plans, showTest: AppConfig.showTestPlan);
}

/// Статус платежа раз в [PaymentPolling.statusInterval], пока он не завершится.
/// Сетевые сбои считаются «ещё не оплачен»; если лимит попыток исчерпан — [PaymentTimeout].
/// Опрос останавливается, когда экран ожидания перестаёт слушать провайдер.
@Riverpod(retry: noRetry)
Stream<PaymentStatus> paymentStatus(Ref ref, String paymentId) async* {
  final api = ref.watch(apiClientProvider);
  final userId = ref.watch(userIdProvider);
  final polling = ref.watch(paymentPollingProvider);

  for (var attempt = 0; attempt < polling.statusAttempts; attempt++) {
    if (attempt > 0) {
      await Future<void>.delayed(polling.statusInterval);
      if (!ref.mounted) return;
    }
    final status = await _statusOrPending(api, userId, paymentId);
    if (status != PaymentStatus.pending) {
      _capturePaymentFinished(ref, paymentId, status);
    }
    yield status;
    if (status != PaymentStatus.pending) return;
  }
  ref
      .read(analyticsProvider)
      .capture(
        AnalyticsEvents.paymentTimeout,
        _paymentProperties(paymentId: paymentId, plan: _planForPayment(ref, paymentId)),
      );
  throw const PaymentTimeout();
}

Future<PaymentStatus> _statusOrPending(ApiClient api, String userId, String paymentId) async {
  try {
    return await api.paymentStatus(userId, paymentId);
  } on DioException catch (e) {
    debugPrint('Статус платежа: временный сбой ${e.type.name}');
    return PaymentStatus.pending;
  }
}

/// Создаёт платёж, открывает страницу оплаты и запоминает платёж для опроса статуса.
Future<void> purchase(MutationTransaction tsx, PaymentPlan plan) async {
  final analytics = tsx.get(analyticsProvider);
  final PaymentCreated payment;
  try {
    payment = await tsx.get(apiClientProvider).createPayment(tsx.get(userIdProvider), plan.key);
  } catch (error) {
    analytics.capture(
      AnalyticsEvents.paymentCreationFailed,
      _paymentProperties(plan: plan, errorType: '${error.runtimeType}'),
    );
    rethrow;
  }

  analytics.capture(AnalyticsEvents.paymentInitiated, _paymentProperties(paymentId: payment.paymentId, plan: plan));
  try {
    await _openPaymentPage(tsx.get(urlLauncherProvider), payment);
  } catch (error) {
    analytics.capture(
      AnalyticsEvents.paymentPageUnavailable,
      _paymentProperties(paymentId: payment.paymentId, plan: plan, errorType: '${error.runtimeType}'),
    );
    rethrow;
  }

  final expiresBefore = switch (tsx.get(subscriptionProvider).value) {
    Active(:final expiresAt) => expiresAt,
    _ => null,
  };
  tsx
      .get(pendingPaymentProvider.notifier)
      .begin(PaymentAttempt(payment: payment, plan: plan, expiresBefore: expiresBefore));
}

Future<void> reopenPayment(MutationTransaction tsx) async {
  final attempt = tsx.get(pendingPaymentProvider);
  if (attempt != null) {
    await _openPaymentPage(tsx.get(urlLauncherProvider), attempt.payment);
  }
}

Future<void> _openPaymentPage(UrlLauncher launch, PaymentCreated payment) async {
  if (!await launch(Uri.parse(payment.confirmationUrl))) {
    throw const PaymentPageUnavailable();
  }
}

/// Провайдер платежей отвечает «оплачен» раньше, чем вебхук продлевает подписку на нашем сервере,
/// поэтому ждём, пока срок подписки реально вырастет, и только потом обновляем подписку.
Future<bool> confirmPayment(MutationTransaction tsx) async {
  final attempt = tsx.get(pendingPaymentProvider);
  if (attempt == null) return false;
  final api = tsx.get(apiClientProvider);
  final userId = tsx.get(userIdProvider);
  final polling = tsx.get(paymentPollingProvider);

  for (var i = 0; i < polling.confirmAttempts; i++) {
    if (i > 0) await Future<void>.delayed(polling.confirmInterval);
    if (await _isExtended(api, userId, attempt.expiresBefore)) {
      await tsx.get(subscriptionProvider.notifier).refresh();
      return true;
    }
  }
  tsx
      .get(analyticsProvider)
      .capture(
        AnalyticsEvents.paymentActivationFailed,
        _paymentProperties(paymentId: attempt.payment.paymentId, plan: attempt.plan),
      );
  throw const PaymentNotActivated();
}

/// Подписка активна и продлена относительно [before] (если подписки раньше не было — просто активна).
Future<bool> _isExtended(ApiClient api, String userId, DateTime? before) async {
  try {
    final status = await api.status(userId);
    final expiresAt = status.expiresAt;
    return status.isActive && (before == null || (expiresAt?.isAfter(before) ?? false));
  } on UserNotFound {
    return false;
  } on DioException catch (e) {
    debugPrint('Проверка продления: временный сбой ${e.type.name}');
    return false;
  }
}

Future<bool> checkSubscription(MutationTransaction tsx) async {
  await tsx.get(subscriptionProvider.notifier).refresh();
  return tsx.get(subscriptionProvider).value is Active;
}
