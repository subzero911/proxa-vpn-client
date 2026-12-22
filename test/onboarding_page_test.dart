import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:proxa_vpn_mobile/data/analytics.dart';
import 'package:proxa_vpn_mobile/features/onboarding/onboarding_page.dart';
import 'package:proxa_vpn_mobile/providers/core_providers.dart';
import 'package:proxa_vpn_mobile/providers/onboarding_provider.dart';

import 'support/analytics_verify.dart';
import 'support/mocks.mocks.dart';

class _FakeOnboardingDone extends OnboardingDone {
  @override
  bool build() => false;

  @override
  Future<void> complete() async {
    state = true;
  }
}

void main() {
  testWidgets('кнопка «Продолжить» завершает онбординг и шлёт onboarding_completed', (tester) async {
    final analytics = MockAnalytics();
    final onboarding = _FakeOnboardingDone();
    final router = GoRouter(
      initialLocation: '/onboarding',
      routes: [
        GoRoute(path: '/onboarding', builder: (_, _) => const OnboardingPage()),
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: Text('home')),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          analyticsProvider.overrideWithValue(analytics),
          onboardingDoneProvider.overrideWith(() => onboarding),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Пользовательским соглашением', findRichText: true), findsOneWidget);
    expect(find.textContaining('Политикой конфиденциальности', findRichText: true), findsOneWidget);

    await tester.tap(find.text('Продолжить'));
    await tester.pumpAndSettle();

    expect(onboarding.state, isTrue);
    verifyAnalyticsEvent(analytics, AnalyticsEvents.onboardingCompleted);
    expect(find.text('home'), findsOneWidget);
  });
}
