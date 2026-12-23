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

class OnboardingPage extends ConsumerWidget {
  const OnboardingPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    Future<void> finish() async {
      ref.read(analyticsProvider).capture(AnalyticsEvents.onboardingCompleted);
      await ref.read(onboardingDoneProvider.notifier).complete();
      if (context.mounted) context.go(Routes.home);
    }

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: SizedBox(
              width: .infinity,
              child: Padding(
                padding: const .symmetric(horizontal: 24, vertical: 16),
                child: Column(
                  children: [
                    const Spacer(),
                    Assets.onboarding.proxa1Privacy.image(height: 160),
                    const SizedBox(height: 24),
                    Text('/* PROXA VPN */', style: mono(textTheme.headlineSmall)?.copyWith(color: scheme.primary)),
                    const Spacer(),
                    const _LegalText(),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: .infinity,
                      child: FilledButton(onPressed: finish, child: const Text('Продолжить')),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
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
    final base = Theme.of(context).textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant);
    final link = base?.copyWith(color: scheme.primary);

    return Text.rich(
      TextSpan(
        style: base,
        children: [
          const TextSpan(text: 'Нажимая «Продолжить», вы подтверждаете, что ознакомились с '),
          TextSpan(text: 'Пользовательским соглашением', style: link, recognizer: _agreement),
          const TextSpan(text: ' и '),
          TextSpan(text: 'Политикой конфиденциальности', style: link, recognizer: _privacy),
          const TextSpan(text: '.'),
        ],
      ),
      textAlign: .center,
    );
  }
}
