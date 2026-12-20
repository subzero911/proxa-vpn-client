import 'package:adapty_flutter/adapty_flutter.dart';
import 'package:flutter_riverpod/experimental/mutation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/errors.dart';
import '../../providers/paywall_provider.dart';
import '../common/mutation_error_listener.dart';

class PaywallPage extends ConsumerWidget {
  const PaywallPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return MutationErrorListener(
      mutations: [purchaseMutation, restoreMutation],
      child: Scaffold(
        appBar: AppBar(title: Text('ПОДПИСКА', style: mono(textTheme.titleLarge))),
        body: SafeArea(
          child: ListView(
            padding: const .all(24),
            children: [
              Text('Полный доступ', style: mono(textTheme.headlineSmall)?.copyWith(color: scheme.primary)),
              const SizedBox(height: 8),
              Text(
                'Все серверы, без ограничений по трафику. Отмена в любой момент.',
                style: textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: 24),
              ...switch (ref.watch(paywallProductsProvider)) {
                AsyncData(:final value) => value.map((product) => _PlanCard(product: product)),
                AsyncError(:final error) => [_PaywallError(message: errorText(error))],
                _ => [const Center(child: CircularProgressIndicator())],
              },
              const SizedBox(height: 16),
              const _RestoreButton(),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlanCard extends ConsumerWidget {
  const _PlanCard({required this.product});

  final AdaptyPaywallProduct product;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final purchasePending = ref.watch(purchaseMutation) is MutationPending;
    final textTheme = Theme.of(context).textTheme;
    final price = product.price.localizedString ?? '${product.price.amount} ${product.price.currencyCode ?? ''}';

    Future<void> buy() async {
      final purchased = await runMutation(purchaseMutation, ref, (tsx) => purchase(tsx, product));
      if ((purchased ?? false) && context.mounted) context.pop();
    }

    return Card(
      child: Padding(
        padding: const .symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: .start,
                spacing: 4,
                children: [
                  Text(_planTitle(product), style: textTheme.titleMedium),
                  Text(price, style: mono(textTheme.bodyLarge)),
                ],
              ),
            ),
            FilledButton(
              onPressed: purchasePending ? null : buy,
              child: const Text('Купить'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Название плана по периоду подписки.
String _planTitle(AdaptyPaywallProduct product) =>
    switch (product.subscription?.period) {
      AdaptySubscriptionPeriod(unit: AdaptyPeriodUnit.week, numberOfUnits: 1) => 'Неделя',
      AdaptySubscriptionPeriod(unit: AdaptyPeriodUnit.month, numberOfUnits: 1) => 'Месяц',
      AdaptySubscriptionPeriod(unit: AdaptyPeriodUnit.year, numberOfUnits: 1) => 'Год',
      _ => product.subscription?.localizedPeriod ?? product.localizedTitle,
    };

class _PaywallError extends ConsumerWidget {
  const _PaywallError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(
    spacing: 8,
    children: [
      Text(message, textAlign: .center, style: TextStyle(color: Theme.of(context).colorScheme.error)),
      TextButton(
        onPressed: () => ref.invalidate(paywallProductsProvider),
        child: const Text('Повторить'),
      ),
    ],
  );
}

class _RestoreButton extends ConsumerWidget {
  const _RestoreButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending = ref.watch(restoreMutation) is MutationPending;
    return TextButton(
      onPressed: pending ? null : () => runMutation(restoreMutation, ref, restorePurchases),
      child: Text(pending ? 'Восстановление...' : 'Восстановить покупки'),
    );
  }
}
