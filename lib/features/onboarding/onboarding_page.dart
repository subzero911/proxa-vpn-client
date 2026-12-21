import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:introduction_screen/introduction_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/router.dart';
import '../../app/theme.dart';
import '../../data/analytics.dart';
import '../../providers/core_providers.dart';
import '../../providers/onboarding_provider.dart';

typedef _Slide = ({IconData icon, String title, String body});

const _slides = <_Slide>[
  (
    icon: Icons.lock_outline,
    title: 'ШИФРОВАНИЕ',
    body: 'Весь трафик идёт через зашифрованный туннель. Провайдер видит только шум.',
  ),
  (
    icon: Icons.visibility_off_outlined,
    title: 'БЕЗ ЛОГОВ',
    body: 'Мы не храним историю подключений и не следим за тем, что вы делаете в сети.',
  ),
  (
    icon: Icons.power_settings_new,
    title: 'ОДИН ТАП',
    body: 'Нажмите кнопку — сервер подберётся автоматически. Или выберите свой из списка.',
  ),
  (
    icon: Icons.hub_outlined,
    title: 'ПРОТОКОЛЫ',
    body: 'VLESS Reality, XHTTP и Hysteria2 — работают там, где обычные VPN блокируют.',
  ),
];

class OnboardingPage extends ConsumerWidget {
  const OnboardingPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    Future<void> finish({required bool skipped}) async {
      ref.read(analyticsProvider).capture(AnalyticsEvents.onboardingCompleted, {'skipped': skipped});
      await ref.read(onboardingDoneProvider.notifier).complete();
      if (context.mounted) context.go(Routes.home);
    }

    return IntroductionScreen(
      globalBackgroundColor: scheme.surface,
      pages: _slides
          .map(
            (slide) => PageViewModel(
              title: slide.title,
              body: slide.body,
              image: Icon(slide.icon, size: 120, color: scheme.primary),
              decoration: PageDecoration(
                titleTextStyle: mono(textTheme.headlineSmall)!.copyWith(color: scheme.primary),
                bodyTextStyle: textTheme.bodyLarge!.copyWith(color: scheme.onSurfaceVariant),
              ),
            ),
          )
          .toList(),
      showSkipButton: true,
      skip: const Text('Пропустить'),
      next: const Icon(Icons.arrow_forward),
      done: const Text('Начать'),
      onDone: () => finish(skipped: false),
      onSkip: () => finish(skipped: true),
      dotsDecorator: DotsDecorator(activeColor: scheme.primary, color: scheme.outlineVariant),
    );
  }
}
