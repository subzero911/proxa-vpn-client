import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../features/home/home_page.dart';
import '../features/hosts/hosts_page.dart';
import '../features/onboarding/onboarding_page.dart';
import '../features/paywall/paywall_page.dart';
import '../features/trial/trial_page.dart';
import '../providers/core_providers.dart';
import '../providers/onboarding_provider.dart';

part 'router.g.dart';

abstract final class Routes {
  static const onboarding = '/onboarding';
  static const home = '/';
  static const hosts = '/hosts';
  static const paywall = '/paywall';
  static const trial = '/trial';
}

@Riverpod(keepAlive: true)
GoRouter router(Ref ref) {
  final router = GoRouter(
    initialLocation: Routes.home,
    observers: ref.watch(analyticsProvider).navigatorObservers,
    redirect: (_, state) {
      final done = ref.read(onboardingDoneProvider);
      final onOnboarding = state.matchedLocation == Routes.onboarding;
      if (!done && !onOnboarding) return Routes.onboarding;
      if (done && onOnboarding) return Routes.home;
      return null;
    },
    routes: [
      GoRoute(
        path: Routes.onboarding,
        name: 'onboarding',
        builder: (_, _) => const OnboardingPage(),
      ),
      GoRoute(
        path: Routes.home,
        name: 'home',
        builder: (_, _) => const HomePage(),
      ),
      GoRoute(
        path: Routes.hosts,
        name: 'hosts',
        builder: (_, _) => const HostsPage(),
      ),
      GoRoute(
        path: Routes.paywall,
        name: 'paywall',
        builder: (_, _) => const PaywallPage(),
      ),
      GoRoute(
        path: Routes.trial,
        name: 'trial',
        pageBuilder: (_, _) =>
            const CupertinoPage(fullscreenDialog: true, child: TrialPage()),
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
}
