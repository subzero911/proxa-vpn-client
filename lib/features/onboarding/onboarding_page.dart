import 'package:flutter/gestures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/router.dart';
import '../../app/theme.dart';
import '../../data/analytics.dart';
import '../../gen/assets.gen.dart';
import '../../providers/core_providers.dart';
import '../../providers/onboarding_provider.dart';

const _userAgreementUrl = 'https://proxa.biz/legal/user_agreement.pdf';
const _privacyPolicyUrl = 'https://proxa.biz/legal/privacy_policy.pdf';

abstract final class OnboardingKeys {
  static const continueButton = ValueKey('onboarding_continue');
  static const analyticsConsent = ValueKey('onboarding_analytics_consent');
  static const allowNotifications = ValueKey('onboarding_allow_notifications');
}

class OnboardingPage extends ConsumerStatefulWidget {
  const OnboardingPage({super.key});

  @override
  ConsumerState<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends ConsumerState<OnboardingPage> {
  final _step = ValueNotifier(0);
  final _analyticsAccepted = ValueNotifier(true);
  var _finishing = false;

  @override
  void dispose() {
    _step.dispose();
    _analyticsAccepted.dispose();
    super.dispose();
  }

  void _next() {
    _step.value++;
  }

  Future<void> _finish() async {
    if (_finishing) return;
    _finishing = true;

    final notifications = ref.read(notificationPermissionProvider);
    if (await notifications.needsRequest) await notifications.request();

    ref.read(analyticsProvider).capture(AnalyticsEvents.onboardingCompleted);
    await ref.read(onboardingDoneProvider.notifier).complete();
    if (mounted) context.go(Routes.home);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: SizedBox(
              width: .infinity,
              child: Padding(
                padding: const .symmetric(horizontal: 24, vertical: 16),
                child: ValueListenableBuilder(
                  valueListenable: _step,
                  builder: (_, step, _) => switch (step) {
                    0 => _AgreementStep(onContinue: _next),
                    1 => _AnalyticsStep(
                      accepted: _analyticsAccepted,
                      onContinue: _next,
                    ),
                    _ => _NotificationsStep(onAllow: _finish),
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OnboardingStep extends StatelessWidget {
  const _OnboardingStep({
    required this.image,
    required this.title,
    required this.content,
    required this.button,
  });

  final Widget image;
  final String title;
  final Widget content;
  final Widget button;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      children: [
        const Spacer(),
        image,
        const SizedBox(height: 24),
        Text(
          title,
          style: mono(textTheme.headlineSmall)?.copyWith(color: scheme.primary),
          textAlign: .center,
        ),
        const Spacer(),
        content,
        const SizedBox(height: 24),
        SizedBox(width: .infinity, child: button),
      ],
    );
  }
}

class _AgreementStep extends StatelessWidget {
  const _AgreementStep({required this.onContinue});

  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) => _OnboardingStep(
    image: Assets.onboarding.proxa1Privacy.image(height: 160),
    title: '/* PROXA VPN */',
    content: const _LegalText(),
    button: FilledButton(
      key: OnboardingKeys.continueButton,
      onPressed: onContinue,
      child: const Text('Продолжить'),
    ),
  );
}

class _AnalyticsStep extends StatelessWidget {
  const _AnalyticsStep({required this.accepted, required this.onContinue});

  final ValueNotifier<bool> accepted;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return ValueListenableBuilder(
      valueListenable: accepted,
      builder: (_, value, _) => _OnboardingStep(
        image: Assets.onboarding.proxa2Analytics.image(height: 160),
        title: 'Аналитика',
        content: Column(
          spacing: 16,
          children: [
            Text(
              'Мы собираем обезличенную аналитику. Это нужно для улучшения работы приложения.',
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: scheme.onSurfaceVariant),
              textAlign: .center,
            ),
            CheckboxListTile(
              key: OnboardingKeys.analyticsConsent,
              value: value,
              onChanged: (checked) => accepted.value = checked ?? false,
              title: const Text('Разрешаю сбор обезличенной аналитики'),
              controlAffinity: .leading,
              contentPadding: .zero,
            ),
          ],
        ),
        button: FilledButton(
          key: OnboardingKeys.continueButton,
          onPressed: value ? onContinue : null,
          child: const Text('Продолжить'),
        ),
      ),
    );
  }
}

class _NotificationsStep extends StatelessWidget {
  const _NotificationsStep({required this.onAllow});

  final VoidCallback onAllow;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return _OnboardingStep(
      image: Assets.onboarding.proxa3Notifications.image(height: 160),
      title: 'Разрешить уведомления',
      content: Text(
        'Сейчас система спросит разрешение на уведомления. Нажмите «Разрешить»: '
        'уведомление в шторке нужно, чтобы Android не отключал VPN в фоне.',
        style: Theme.of(context).textTheme.bodyMedium
            ?.copyWith(color: scheme.onSurfaceVariant),
        textAlign: .center,
      ),
      button: FilledButton(
        key: OnboardingKeys.allowNotifications,
        onPressed: onAllow,
        child: const Text('Разрешить'),
      ),
    );
  }
}

/// Согласие с документами; названия документов кликабельны.
class _LegalText extends StatefulWidget {
  const _LegalText();

  @override
  State<_LegalText> createState() => _LegalTextState();
}

class _LegalTextState extends State<_LegalText> {
  late final TapGestureRecognizer _agreement = TapGestureRecognizer()
    ..onTap = () => launchUrl(Uri.parse(_userAgreementUrl));
  late final TapGestureRecognizer _privacy = TapGestureRecognizer()
    ..onTap = () => launchUrl(Uri.parse(_privacyPolicyUrl));

  @override
  void dispose() {
    _agreement.dispose();
    _privacy.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final base = Theme.of(context).textTheme.bodyMedium
        ?.copyWith(color: scheme.onSurfaceVariant);
    final link = base?.copyWith(color: scheme.primary);

    return Text.rich(
      TextSpan(
        style: base,
        children: [
          const TextSpan(
            text: 'Нажимая «Продолжить», вы подтверждаете, что ознакомились с ',
          ),
          TextSpan(
            text: 'Пользовательским соглашением',
            style: link,
            recognizer: _agreement,
          ),
          const TextSpan(text: ' и '),
          TextSpan(
            text: 'Политикой конфиденциальности',
            style: link,
            recognizer: _privacy,
          ),
          const TextSpan(text: '.'),
        ],
      ),
      textAlign: .center,
    );
  }
}
