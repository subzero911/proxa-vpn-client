import 'package:flutter_riverpod/experimental/mutation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/errors.dart';
import '../../gen/assets.gen.dart';
import '../../providers/subscription_provider.dart';

class TrialPage extends ConsumerWidget {
  const TrialPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final pending = ref.watch(startTrialMutation) is MutationPending;

    ref.listen(startTrialMutation, (_, next) {
      if (next is MutationSuccess && context.mounted) context.pop();
    });

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: const CloseButton(),
        title: Text('ПРОБНЫЙ ПЕРИОД', style: mono(textTheme.titleLarge)),
      ),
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
                    Assets.onboarding.proxaTrial.image(height: 180),
                    const SizedBox(height: 24),
                    Text(
                      'Триал',
                      style: mono(textTheme.headlineSmall)
                          ?.copyWith(color: scheme.primary),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Триал предоставляется единоразово на три дня, чтобы вы могли проверить качество VPN. '
                      'По окончании вам нужно будет купить подписку. Цены указаны на странице тарифов',
                      style: textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                      textAlign: .center,
                    ),
                    const Spacer(),
                    SizedBox(
                      width: .infinity,
                      child: FilledButton(
                        onPressed: pending
                            ? null
                            : () => runMutation(
                                startTrialMutation,
                                ref,
                                (tsx) => tsx
                                    .get(subscriptionProvider.notifier)
                                    .startTrial(),
                              ),
                        child: Text(
                          pending ? 'Запуск...' : 'Начать пробный период',
                        ),
                      ),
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
