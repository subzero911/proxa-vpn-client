import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxa_vpn_mobile/data/api/api_errors.dart';
import 'package:proxa_vpn_mobile/data/api/models/payment_models.dart';
import 'package:proxa_vpn_mobile/data/api/models/subscription_models.dart';
import 'package:proxa_vpn_mobile/domain/subscription_state.dart';
import 'package:proxa_vpn_mobile/providers/paywall_provider.dart';
import 'package:proxa_vpn_mobile/providers/subscription_provider.dart';

import 'support/fake_api_client.dart';
import 'support/payment_test_env.dart';

const _plan = PaymentPlan(key: '30d', label: '1 месяц', days: 30, price: 399);
const _payment = PaymentCreated(confirmationUrl: 'https://pay.example/x', paymentId: 'pay-1');

final _oldStatus = SubscriptionStatus(isActive: true, expiresAt: DateTime.utc(2030));
final _extendedStatus = SubscriptionStatus(isActive: true, expiresAt: DateTime.utc(2030, 1, 31));
final _networkError = DioException(requestOptions: RequestOptions(), type: DioExceptionType.connectionError);

PaymentTestEnv _setup(
  FakeApiClient api, {
  SubscriptionState state = const NoUser(),
  SubscriptionState? afterRefresh,
  PaymentPolling? polling,
  bool canLaunch = true,
}) => polling == null
    ? PaymentTestEnv(api: api, subscriptionState: state, afterRefresh: afterRefresh, canLaunch: canLaunch)
    : PaymentTestEnv(
        api: api,
        subscriptionState: state,
        afterRefresh: afterRefresh,
        polling: polling,
        canLaunch: canLaunch,
      );

/// Слушает опрос статуса, пока он не завершится; возвращает все полученные состояния.
Future<List<AsyncValue<PaymentStatus>>> _poll(ProviderContainer container, String paymentId) async {
  final states = <AsyncValue<PaymentStatus>>[];
  final done = Completer<void>();
  container.listen(paymentStatusProvider(paymentId), (_, next) {
    states.add(next);
    final finished = next is AsyncError || (next is AsyncData<PaymentStatus> && next.value != PaymentStatus.pending);
    if (finished && !done.isCompleted) done.complete();
  });
  await done.future.timeout(const Duration(seconds: 5));
  return states;
}

void _startWaiting(PaymentTestEnv env, {DateTime? expiresBefore}) => env.container
    .read(pendingPaymentProvider.notifier)
    .begin(PaymentAttempt(payment: _payment, expiresBefore: expiresBefore));

void main() {
  group('тарифы', () {
    test('берутся с сервера: без тестового, по возрастанию срока', () async {
      final api = FakeApiClient(
        plansResult: const [
          PaymentPlan(key: '365d', label: '1 год', days: 365, price: 2999),
          PaymentPlan(key: 'test_3days', label: '3 дня', days: 3, price: 1),
          PaymentPlan(key: '7d', label: '1 неделя', days: 7, price: 149),
          _plan,
        ],
      );
      final env = _setup(api);

      final plans = await env.container.read(paymentPlansProvider.future);

      expect(plans.map((p) => p.key), ['7d', '30d', '365d']);
    });
  });

  group('покупка', () {
    test('создаёт платёж, открывает страницу оплаты и запоминает платёж', () async {
      final api = FakeApiClient();
      final env = _setup(api, state: Active(hosts: const [], expiresAt: DateTime.utc(2030)));
      await env.container.read(subscriptionProvider.future);

      await purchaseMutation.run(env.container, (tsx) => purchase(tsx, _plan));

      expect(api.createdPayments, [(userId: 'ios-test', planKey: '30d')]);
      expect(env.launched, [Uri.parse('https://pay.example/x')]);
      final attempt = env.container.read(pendingPaymentProvider);
      expect(attempt?.payment.paymentId, 'pay-1');
      expect(attempt?.expiresBefore, DateTime.utc(2030));
    });

    test('без подписки срок «до оплаты» не задан', () async {
      final env = _setup(FakeApiClient());
      await env.container.read(subscriptionProvider.future);

      await purchaseMutation.run(env.container, (tsx) => purchase(tsx, _plan));

      expect(env.container.read(pendingPaymentProvider)?.expiresBefore, isNull);
    });

    test('браузер не открылся → PaymentPageUnavailable, платёж не запоминается', () async {
      final env = _setup(FakeApiClient(), canLaunch: false);

      await expectLater(
        purchaseMutation.run(env.container, (tsx) => purchase(tsx, _plan)),
        throwsA(isA<PaymentPageUnavailable>()),
      );

      expect(env.container.read(pendingPaymentProvider), isNull);
    });

    test('сервер не создал платёж → страница оплаты не открывается', () async {
      final env = _setup(FakeApiClient(createError: const PaymentCreationFailed()));

      await expectLater(
        purchaseMutation.run(env.container, (tsx) => purchase(tsx, _plan)),
        throwsA(isA<PaymentCreationFailed>()),
      );

      expect(env.launched, isEmpty);
      expect(env.container.read(pendingPaymentProvider), isNull);
    });

    test('повторное открытие страницы оплаты использует ту же ссылку', () async {
      final env = _setup(FakeApiClient());
      _startWaiting(env);

      await reopenPaymentMutation.run(env.container, reopenPayment);

      expect(env.launched, [Uri.parse('https://pay.example/x')]);
    });
  });

  group('опрос статуса платежа', () {
    test('идёт, пока платёж не оплачен', () async {
      final api = FakeApiClient(
        paymentStatuses: const [PaymentStatus.pending, PaymentStatus.pending, PaymentStatus.succeeded],
      );
      final env = _setup(api);

      final states = await _poll(env.container, 'pay-1');

      expect(states.last, const AsyncData(PaymentStatus.succeeded));
      expect(api.paymentStatusCalls, 3);
    });

    test('сетевой сбой не прерывает опрос', () async {
      final api = FakeApiClient(paymentStatuses: [_networkError, PaymentStatus.succeeded]);
      final env = _setup(api);

      final states = await _poll(env.container, 'pay-1');

      expect(states.last, const AsyncData(PaymentStatus.succeeded));
      expect(api.paymentStatusCalls, 2);
    });

    test('отмена платежа завершает опрос', () async {
      final api = FakeApiClient(paymentStatuses: const [PaymentStatus.pending, PaymentStatus.canceled]);
      final env = _setup(api);

      final states = await _poll(env.container, 'pay-1');

      expect(states.last, const AsyncData(PaymentStatus.canceled));
    });

    test('по исчерпании попыток — PaymentTimeout', () async {
      final api = FakeApiClient();
      final env = _setup(
        api,
        polling: const PaymentPolling(statusInterval: Duration.zero, statusAttempts: 3),
      );

      final states = await _poll(env.container, 'pay-1');

      expect(states.last, isA<AsyncError<PaymentStatus>>().having((s) => s.error, 'error', isA<PaymentTimeout>()));
      expect(api.paymentStatusCalls, 3);
    });
  });

  group('подтверждение оплаты', () {
    test('ждёт, пока срок подписки вырастет, и обновляет подписку', () async {
      final api = FakeApiClient(subscriptionStatuses: [_oldStatus, _oldStatus, _extendedStatus]);
      final env = _setup(api);
      _startWaiting(env, expiresBefore: DateTime.utc(2030));

      final confirmed = await confirmPaymentMutation.run(env.container, confirmPayment);

      expect(confirmed, isTrue);
      expect(api.statusCalls, 3);
      expect(env.refreshes, 1);
    });

    test('без подписки до оплаты достаточно, что она стала активной', () async {
      final api = FakeApiClient(subscriptionStatuses: [const UserNotFound(), _extendedStatus]);
      final env = _setup(api);
      _startWaiting(env);

      final confirmed = await confirmPaymentMutation.run(env.container, confirmPayment);

      expect(confirmed, isTrue);
      expect(api.statusCalls, 2);
    });

    test('сетевой сбой при проверке не прерывает ожидание', () async {
      final api = FakeApiClient(subscriptionStatuses: [_networkError, _extendedStatus]);
      final env = _setup(api);
      _startWaiting(env, expiresBefore: DateTime.utc(2030));

      expect(await confirmPaymentMutation.run(env.container, confirmPayment), isTrue);
    });

    test('подписка не продлилась → PaymentNotActivated, подписка не обновляется', () async {
      final api = FakeApiClient(subscriptionStatuses: [_oldStatus]);
      final env = _setup(
        api,
        polling: const PaymentPolling(statusInterval: Duration.zero, confirmInterval: Duration.zero, confirmAttempts: 3),
      );
      _startWaiting(env, expiresBefore: DateTime.utc(2030));

      await expectLater(
        confirmPaymentMutation.run(env.container, confirmPayment),
        throwsA(isA<PaymentNotActivated>()),
      );

      expect(api.statusCalls, 3);
      expect(env.refreshes, 0);
    });

    test('без ожидающего платежа подтверждать нечего', () async {
      final api = FakeApiClient(subscriptionStatuses: [_extendedStatus]);
      final env = _setup(api);

      expect(await confirmPaymentMutation.run(env.container, confirmPayment), isFalse);
      expect(api.statusCalls, 0);
    });
  });

  group('проверка оплаты', () {
    test('обновляет подписку и сообщает, что она активна', () async {
      final env = _setup(FakeApiClient(), afterRefresh: Active(hosts: const [], expiresAt: DateTime.utc(2030)));
      await env.container.read(subscriptionProvider.future);

      final active = await checkSubscriptionMutation.run(env.container, checkSubscription);

      expect(active, isTrue);
      expect(env.refreshes, 1);
    });

    test('подписки по-прежнему нет', () async {
      final env = _setup(FakeApiClient());
      await env.container.read(subscriptionProvider.future);

      expect(await checkSubscriptionMutation.run(env.container, checkSubscription), isFalse);
    });
  });
}
