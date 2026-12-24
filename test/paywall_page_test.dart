import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:proxa_vpn_mobile/app/theme.dart';
import 'package:proxa_vpn_mobile/core/errors.dart';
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
    return const Scaffold(body: Text('home'));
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

Future<void> _buy(WidgetTester tester, String planLabel) async {
  await tester.tap(find.descendant(of: find.widgetWithText(Card, planLabel), matching: find.text('Купить')));
  // Мутация покупки, затем перестройка экрана и первый опрос статуса.
  await tester.pump();
  await tester.pump();
  await tester.pump();
}

void main() {
  testWidgets('показывает тарифы сервера с ценами, тестовый скрыт', (tester) async {
    final env = _env();
    await _openPaywall(tester, env);

    expect(verifyAnalyticsEventProperties(env.analytics, AnalyticsEvents.plansOpened), {'show_test': false});
    expect(find.text('1 неделя'), findsOneWidget);
    expect(find.text('149 ₽'), findsOneWidget);
    expect(find.text('1 месяц'), findsOneWidget);
    expect(find.text('399 ₽'), findsOneWidget);
    expect(find.text('Купить'), findsNWidgets(2));
    expect(find.text('3 дня'), findsNothing);
    expect(find.text('Проверить оплату'), findsOneWidget);
  });

  testWidgets('ошибка загрузки тарифов: текст и повтор', (tester) async {
    final env = _env(
      plansError: DioException(requestOptions: RequestOptions(), type: DioExceptionType.connectionError),
    );
    await _openPaywall(tester, env);

    expect(find.text('Сервер недоступен. Проверьте интернет и адрес API'), findsOneWidget);
    expect(find.text('Купить'), findsNothing);

    await tester.tap(find.text('Повторить'));
    await tester.pumpAndSettle();

    verify(env.api.plans()).called(2);
  });

  testWidgets('pull-to-refresh обновляет тарифы', (tester) async {
    final env = _env();
    await _openPaywall(tester, env);

    expect(find.byType(CupertinoSliverRefreshControl, skipOffstage: false), findsOneWidget);
    await tester.fling(find.text('Полный доступ'), const Offset(0, 300), 1000);
    await tester.pumpAndSettle();

    verify(env.api.plans()).called(2);
  });

  testWidgets('«Купить» создаёт платёж, открывает страницу оплаты и показывает ожидание', (tester) async {
    final env = _env();
    await _openPaywall(tester, env);

    await _buy(tester, '1 месяц');

    verify(env.api.createPayment('ios-test', '30d')).called(1);
    expect(env.launched, [Uri.parse('https://pay.example/x')]);
    expect(find.text('Ожидаем оплату…'), findsOneWidget);
    expect(find.text('Купить'), findsNothing);
    expect(find.text('Открыть страницу оплаты'), findsOneWidget);

    await tester.tap(find.text('Открыть страницу оплаты'));
    await tester.pump();

    expect(env.launched, hasLength(2));

    // Завершаем ожидание, чтобы в тесте не осталось таймера опроса.
    await tester.tap(find.text('Отмена'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('«Отмена» возвращает к тарифам и останавливает опрос', (tester) async {
    final env = _env();
    await _openPaywall(tester, env);
    await _buy(tester, '1 месяц');
    verify(env.api.paymentStatus('ios-test', 'pay-1')).called(greaterThan(0));

    await tester.tap(find.text('Отмена'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));

    expect(find.text('Купить'), findsNWidgets(2));
    expect(find.text('Ожидаем оплату…'), findsNothing);
    verifyNever(env.api.paymentStatus('ios-test', 'pay-1'));
  });

  testWidgets('оплата подтверждена: подписка обновлена, экран закрывается', (tester) async {
    final env = _env(
      paymentStatuses: const [PaymentStatus.pending, PaymentStatus.succeeded],
      subscriptionStatuses: [_extendedStatus],
    );
    await _openPaywall(tester, env);
    await _buy(tester, '1 месяц');
    expect(find.text('Ожидаем оплату…'), findsOneWidget);

    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(find.text('home'), findsOneWidget);
    expect(find.text('Оплата прошла успешно! Подписка активирована'), findsOneWidget);
    expect(env.refreshes, 1);
  });

  testWidgets('платёж отменён: сообщение и возврат к тарифам', (tester) async {
    final env = _env(paymentStatuses: const [PaymentStatus.canceled]);
    await _openPaywall(tester, env);

    await _buy(tester, '1 месяц');
    await tester.pump();

    expect(find.text('Платёж был отменён'), findsOneWidget);
    expect(find.text('Ожидаем оплату…'), findsNothing);
    expect(find.text('Купить'), findsNWidgets(2));
  });

  testWidgets('оплата получена, но подписка не продлилась: сообщение и возврат к тарифам', (tester) async {
    final env = _env(
      paymentStatuses: const [PaymentStatus.succeeded],
      subscriptionStatuses: [SubscriptionStatus(isActive: true, expiresAt: DateTime.utc(2030))],
    );
    await _openPaywall(tester, env);

    await _buy(tester, '1 месяц');
    // Десять проверок продления с паузой в секунду.
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();

    expect(find.textContaining('подписка скоро активируется'), findsOneWidget);
    expect(find.text('Купить'), findsNWidgets(2));
    expect(find.text('home'), findsNothing);
    expect(env.refreshes, 0);
  });

  testWidgets('браузер не открылся: сообщение, ожидание не начинается', (tester) async {
    final env = _env(canLaunch: false);
    await _openPaywall(tester, env);

    await _buy(tester, '1 месяц');

    expect(find.text(errorText(const PaymentPageUnavailable())), findsOneWidget);
    expect(find.text('Ожидаем оплату…'), findsNothing);
    expect(find.text('Купить'), findsNWidgets(2));
  });

  testWidgets('сервер не создал платёж: сообщение, страница оплаты не открывается', (tester) async {
    final env = _env(createError: const PaymentCreationFailed());
    await _openPaywall(tester, env);

    await _buy(tester, '1 месяц');

    expect(find.text('Не удалось создать платёж. Попробуйте позже'), findsOneWidget);
    expect(env.launched, isEmpty);
  });

  testWidgets('«Проверить оплату»: подписка активна — экран закрывается', (tester) async {
    final env = _env(afterRefresh: _active);
    await _openPaywall(tester, env);

    await tester.tap(find.text('Проверить оплату'));
    await tester.pumpAndSettle();

    expect(env.refreshes, 1);
    expect(find.text('home'), findsOneWidget);
    expect(find.text('Подписка активна'), findsOneWidget);
  });

  testWidgets('«Проверить оплату»: подписки пока нет — остаёмся на экране', (tester) async {
    final env = PaymentTestEnv(
      api: mockPaymentApi(plansResult: _plans),
      polling: _polling,
    );
    await _openPaywall(tester, env);

    await tester.tap(find.text('Проверить оплату'));
    await tester.pumpAndSettle();

    expect(find.text('Активной подписки пока нет'), findsOneWidget);
    expect(find.text('Проверить оплату'), findsOneWidget);
  });
}
