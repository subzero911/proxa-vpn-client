import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:mockito/mockito.dart';
import 'package:proxa_vpn_mobile/data/api/models/payment_models.dart';
import 'package:proxa_vpn_mobile/data/api/models/subscription_models.dart';
import 'package:proxa_vpn_mobile/domain/subscription_state.dart';
import 'package:proxa_vpn_mobile/providers/core_providers.dart';
import 'package:proxa_vpn_mobile/providers/paywall_provider.dart';
import 'package:proxa_vpn_mobile/providers/subscription_provider.dart';

import 'fake_subscription.dart';
import 'mocks.mocks.dart';

const _link = 'vless://b831381d-6324-4d53-ad4f-8cda48b30811@nl.example.com:443?security=tls&type=xhttp&path=%2Fxh#NL';

Future<T> _queued<T>(List<Object> responses, int call) {
  final response = responses[call < responses.length ? call : responses.length - 1];
  if (response is T) return Future<T>.value(response as T);
  return Future<T>.error(response);
}

/// Настраивает мок API для тестов оплаты; очереди ответов повторяют последний элемент.
MockApiClient mockPaymentApi({
  List<PaymentPlan> plansResult = const [],
  PaymentCreated created = const PaymentCreated(confirmationUrl: 'https://pay.example/x', paymentId: 'pay-1'),
  List<Object> paymentStatuses = const [PaymentStatus.pending],
  List<Object> subscriptionStatuses = const [],
  Object? plansError,
  Object? createError,
}) {
  final api = MockApiClient();
  var paymentStatusCalls = 0;
  var statusCalls = 0;
  when(api.plans()).thenAnswer((_) async {
    if (plansError != null) throw plansError;
    return plansResult;
  });
  when(api.createPayment(any, any)).thenAnswer((_) async {
    if (createError != null) throw createError;
    return created;
  });
  when(api.paymentStatus(any, any)).thenAnswer((_) => _queued<PaymentStatus>(paymentStatuses, paymentStatusCalls++));
  when(api.status(any)).thenAnswer((_) => _queued<SubscriptionStatus>(subscriptionStatuses, statusCalls++));
  when(api.subscriptionUrl(any)).thenAnswer((_) async => 'https://panel.example.com/sub/token');
  when(api.downloadSubscription(any)).thenAnswer((_) async => _link);
  when(api.startTrial(any)).thenAnswer((_) async {});
  return api;
}

/// Подмены для тестов оплаты: API, подписка, опрос без пауз и «браузер», запоминающий открытые ссылки.
class PaymentTestEnv {
  PaymentTestEnv({
    required this.api,
    this.subscriptionState = const NoUser(),
    this.afterRefresh,
    this.polling = const PaymentPolling(statusInterval: Duration.zero, confirmInterval: Duration.zero),
    this.canLaunch = true,
    MockAnalytics? analytics,
  }) : analytics = analytics ?? MockAnalytics();

  final MockApiClient api;
  final MockAnalytics analytics;

  /// Состояние подписки до оплаты и после [Subscription.refresh] (если задано).
  final SubscriptionState subscriptionState;
  final SubscriptionState? afterRefresh;
  final PaymentPolling polling;
  final bool canLaunch;

  /// Ссылки, которые приложение пыталось открыть в браузере.
  final launched = <Uri>[];

  /// Сколько раз обновлялась подписка.
  var refreshes = 0;

  /// Для тестов провайдеров; создаётся при первом обращении внутри теста.
  late final container = ProviderContainer.test(overrides: overrides);

  List<Override> get overrides => [
    apiClientProvider.overrideWithValue(api),
    userIdProvider.overrideWithValue('ios-test'),
    analyticsProvider.overrideWithValue(analytics),
    paymentPollingProvider.overrideWithValue(polling),
    urlLauncherProvider.overrideWithValue((url) async {
      launched.add(url);
      return canLaunch;
    }),
    subscriptionProvider.overrideWith(
      () => FakeSubscription(subscriptionState, afterRefresh: afterRefresh, onRefresh: () => refreshes++),
    ),
  ];
}
