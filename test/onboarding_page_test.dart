import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mockito/mockito.dart';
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
  testWidgets('онбординг запрашивает уведомления и завершается', (tester) async {
    final analytics = MockAnalytics();
    final notifications = MockNotificationPermission();
    when(notifications.needsRequest).thenAnswer((_) async => true);
    when(notifications.request()).thenAnswer((_) async {});
    final onboarding = _FakeOnboardingDone();
    const homeKey = ValueKey('home');
    final router = GoRouter(
      initialLocation: '/onboarding',
      routes: [
        GoRoute(path: '/onboarding', builder: (_, _) => const OnboardingPage()),
        GoRoute(path: '/', builder: (_, _) => const Scaffold(body: SizedBox(key: homeKey))),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          analyticsProvider.overrideWithValue(analytics),
          notificationPermissionProvider.overrideWithValue(notifications),
          onboardingDoneProvider.overrideWith(() => onboarding),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(OnboardingKeys.continueButton));
    await tester.pumpAndSettle();

    expect(find.byKey(OnboardingKeys.analyticsConsent), findsOneWidget);
    expect(tester.widget<CheckboxListTile>(find.byKey(OnboardingKeys.analyticsConsent)).value, isTrue);

    await tester.tap(find.byKey(OnboardingKeys.continueButton));
    await tester.pumpAndSettle();

    expect(find.byKey(OnboardingKeys.allowNotifications), findsOneWidget);

    await tester.tap(find.byKey(OnboardingKeys.allowNotifications));
    await tester.pumpAndSettle();

    verify(notifications.request()).called(1);
    expect(onboarding.state, isTrue);
    verifyAnalyticsEvent(analytics, AnalyticsEvents.onboardingCompleted);
    expect(find.byKey(homeKey), findsOneWidget);
  });
}
