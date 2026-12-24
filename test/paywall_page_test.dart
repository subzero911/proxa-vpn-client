import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:proxa_vpn_mobile/app/theme.dart';
import 'package:proxa_vpn_mobile/data/analytics.dart';
import 'package:proxa_vpn_mobile/data/api/api_errors.dart';
import 'package:proxa_vpn_mobile/data/api/models/payment_models.dart';
import 'package:proxa_vpn_mobile/data/api/models/subscription_models.dart';
import 'package:proxa_vpn_mobile/domain/subscription_state.dart';
import 'package:proxa_vpn_mobile/features/paywall/paywall_page.dart';
import 'package:proxa_vpn_mobile/providers/paywall_provider.dart';
import 'package:proxa_vpn_mobile/providers/subscription_provider.dart';

import 'support/analytics_verify.dart';
import 'support/payment_test_env.dart';

const _plans = [
  PaymentPlan(key: 'test_3days', label: '3 дня', days: 3, price: 1),
  PaymentPlan(key: '30d', label: '1 месяц', days: 30, price: 399),
  PaymentPlan(key: '7d', label: '1 неделя', days: 7, price: 149),
];
const _homeKey = ValueKey('home');

/// Паузы в секунду: в FakeAsync нулевые паузы зациклили бы опрос внутри одного pump.
const _polling = PaymentPolling(statusInterval: Duration(seconds: 1), confirmInterval: Duration(seconds: 1));

final _active = Active(hosts: const [], expiresAt: DateTime.utc(2030));
final _extendedStatus = SubscriptionStatus(isActive: true, expiresAt: DateTime.utc(2030, 1, 31));

PaymentTestEnv _env({
  List<Object> paymentStatuses = const [PaymentStatus.pending],
  List<Object> subscriptionStatuses = const [],
  Object? createError,
  Object? plansError,
  SubscriptionState? afterRefresh,
  bool canLaunch = true,
}) => PaymentTestEnv(
  api: mockPaymentApi(
    plansResult: _plans,
    paymentStatuses: paymentStatuses,
    subscriptionStatuses: subscriptionStatuses,
    createError: createError,
    plansError: plansError,
  ),
  subscriptionState: _active,
  afterRefresh: afterRefresh,
  polling: _polling,
  canLaunch: canLaunch,
);

/// Заглушка главного экрана: как и настоящий, держит загруженную подписку.
class _FakeHome extends ConsumerWidget {
  const _FakeHome();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(subscriptionProvider);
    return const Scaffold(body: SizedBox(key: _homeKey));
  }
}

/// Открывает экран оплаты поверх заглушки «home», чтобы проверять закрытие экрана.
Future<void> _openPaywall(WidgetTester tester, PaymentTestEnv env) async {
  final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (_, _) => const _FakeHome()),
      GoRoute(path: '/paywall', builder: (_, _) => const PaywallPage()),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: env.overrides,
      child: MaterialApp.router(theme: appTheme, routerConfig: router),
    ),
  );
  unawaited(router.push('/paywall'));
  await tester.pumpAndSettle();
}

Future<void> _buy(WidgetTester tester, String planKey) async {
  await tester.tap(find.byKey(PaywallKeys.buyButton(planKey)));
  // Мутация покупки, затем перестройка экрана и первый опрос статуса.
  await tester.pump();
  await tester.pump();
  await tester.pump();
}

void main() {
  testWidgets('показывает тарифы сервера по возрастанию срока, тестовый скрыт', (tester) async {
    final env = _env();
    await _openPaywall(tester, env);

    expect(verifyAnalyticsEventProperties(env.analytics, AnalyticsEvents.plansOpened), {'show_test': false});
    expect(find.byKey(PaywallKeys.planCard('7d')), findsOneWidget);
    expect(find.byKey(PaywallKeys.planCard('30d')), findsOneWidget);
    expect(find.byKey(PaywallKeys.buyButton('7d')), findsOneWidget);
    expect(find.byKey(PaywallKeys.buyButton('30d')), findsOneWidget);
    expect(find.byKey(PaywallKeys.planCard('test_3days')), findsNothing);
    expect(find.byKey(PaywallKeys.checkPayment), findsOneWidget);
    expect(
      tester.getTopLeft(find.byKey(PaywallKeys.planCard('7d'))).dy,
      lessThan(tester.getTopLeft(find.byKey(PaywallKeys.planCard('30d'))).dy),
    );
  });

  testWidgets('ошибка загрузки тарифов: повтор перезапрашивает список', (tester) async {
    final env = _env(
      plansError: DioException(requestOptions: RequestOptions(), type: DioExceptionType.connectionError),
    );
    await _openPaywall(tester, env);

    expect(find.byKey(PaywallKeys.plansError), findsOneWidget);
    expect(find.byKey(PaywallKeys.buyButton('30d')), findsNothing);

    await tester.tap(find.byKey(PaywallKeys.retryPlans));
    await tester.pumpAndSettle();

    verify(env.api.plans()).called(2);
  });

  testWidgets('покупка создаёт платёж, открывает страницу оплаты и показывает ожидание', (tester) async {
    final env = _env();
    await _openPaywall(tester, env);

    await _buy(tester, '30d');

    verify(env.api.createPayment('ios-test', '30d')).called(1);
    expect(env.launched, [Uri.parse('https://pay.example/x')]);
    expect(find.byKey(PaywallKeys.waitingCard), findsOneWidget);
    expect(find.byKey(PaywallKeys.buyButton('30d')), findsNothing);
    expect(find.byKey(PaywallKeys.reopenPayment), findsOneWidget);

    await tester.tap(find.byKey(PaywallKeys.reopenPayment));
    await tester.pump();

    expect(env.launched, hasLength(2));

    // Завершаем ожидание, чтобы в тесте не осталось таймера опроса.
    await tester.tap(find.byKey(PaywallKeys.cancelWaiting));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('отмена ожидания возвращает к тарифам и останавливает опрос', (tester) async {
    final env = _env();
    await _openPaywall(tester, env);
    await _buy(tester, '30d');
    verify(env.api.paymentStatus('ios-test', 'pay-1')).called(greaterThan(0));

    await tester.tap(find.byKey(PaywallKeys.cancelWaiting));
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));

    expect(find.byKey(PaywallKeys.buyButton('7d')), findsOneWidget);
    expect(find.byKey(PaywallKeys.buyButton('30d')), findsOneWidget);
    expect(find.byKey(PaywallKeys.waitingCard), findsNothing);
    verifyNever(env.api.paymentStatus('ios-test', 'pay-1'));
  });

  testWidgets('оплата подтверждена: подписка обновлена, экран закрывается', (tester) async {
    final env = _env(
      paymentStatuses: const [PaymentStatus.pending, PaymentStatus.succeeded],
      subscriptionStatuses: [_extendedStatus],
    );
    await _openPaywall(tester, env);
    await _buy(tester, '30d');
    expect(find.byKey(PaywallKeys.waitingCard), findsOneWidget);

    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(find.byKey(_homeKey), findsOneWidget);
    expect(find.byType(SnackBar), findsOneWidget);
    final snackBar = tester.widget<SnackBar>(find.byType(SnackBar));
    expect(snackBar.backgroundColor, appTheme.colorScheme.primary);
    expect((snackBar.content as Text).style?.color, appTheme.colorScheme.onPrimary);
    expect(env.refreshes, 1);
  });

  testWidgets('платёж отменён: сообщение и возврат к тарифам', (tester) async {
    final env = _env(paymentStatuses: const [PaymentStatus.canceled]);
    await _openPaywall(tester, env);

    await _buy(tester, '30d');
    await tester.pump();

    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.byKey(PaywallKeys.waitingCard), findsNothing);
    expect(find.byKey(PaywallKeys.buyButton('7d')), findsOneWidget);
    expect(find.byKey(PaywallKeys.buyButton('30d')), findsOneWidget);
  });

  testWidgets('оплата получена, но подписка не продлилась: сообщение и возврат к тарифам', (tester) async {
    final env = _env(
      paymentStatuses: const [PaymentStatus.succeeded],
      subscriptionStatuses: [SubscriptionStatus(isActive: true, expiresAt: DateTime.utc(2030))],
    );
    await _openPaywall(tester, env);

    await _buy(tester, '30d');
    // Десять проверок продления с паузой в секунду.
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();

    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.byKey(PaywallKeys.buyButton('7d')), findsOneWidget);
    expect(find.byKey(PaywallKeys.buyButton('30d')), findsOneWidget);
    expect(find.byKey(_homeKey), findsNothing);
    expect(env.refreshes, 0);
  });

  testWidgets('браузер не открылся: сообщение, ожидание не начинается', (tester) async {
    final env = _env(canLaunch: false);
    await _openPaywall(tester, env);

    await _buy(tester, '30d');

    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.byKey(PaywallKeys.waitingCard), findsNothing);
    expect(find.byKey(PaywallKeys.buyButton('7d')), findsOneWidget);
    expect(find.byKey(PaywallKeys.buyButton('30d')), findsOneWidget);
  });

  testWidgets('сервер не создал платёж: сообщение, страница оплаты не открывается', (tester) async {
    final env = _env(createError: const PaymentCreationFailed());
    await _openPaywall(tester, env);

    await _buy(tester, '30d');

    expect(find.byType(SnackBar), findsOneWidget);
    expect(env.launched, isEmpty);
  });

  testWidgets('проверка оплаты: подписка активна — экран закрывается', (tester) async {
    final env = _env(afterRefresh: _active);
    await _openPaywall(tester, env);

    await tester.tap(find.byKey(PaywallKeys.checkPayment));
    await tester.pumpAndSettle();

    expect(env.refreshes, 1);
    expect(find.byKey(_homeKey), findsOneWidget);
    expect(find.byType(SnackBar), findsOneWidget);
  });

  testWidgets('проверка оплаты: подписки пока нет — остаёмся на экране', (tester) async {
    final env = PaymentTestEnv(api: mockPaymentApi(plansResult: _plans), polling: _polling);
    await _openPaywall(tester, env);

    await tester.tap(find.byKey(PaywallKeys.checkPayment));
    await tester.pumpAndSettle();

    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.byKey(PaywallKeys.checkPayment), findsOneWidget);
  });
}
