import 'package:adapty_flutter/adapty_flutter.dart';
import 'package:flutter_riverpod/experimental/mutation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../core/config.dart';
import 'subscription_provider.dart';

part 'paywall_provider.g.dart';

/// Покупка; результат — true, если покупка прошла.
final purchaseMutation = Mutation<bool>();
final restoreMutation = Mutation<void>();

/// Продукты пейвола, отсортированные по длительности (неделя → месяц → год).
@riverpod
Future<List<AdaptyPaywallProduct>> paywallProducts(Ref ref) async {
  final flow = await Adapty().getFlow(placementId: AppConfig.adaptyPlacementId);
  final products = await Adapty().getPaywallProducts(flow: flow);
  return [...products]..sort((a, b) => _periodDays(a).compareTo(_periodDays(b)));
}

int _periodDays(AdaptyPaywallProduct product) {
  final period = product.subscription?.period;
  if (period == null) return 1 << 30;
  final unitDays = switch (period.unit) {
    AdaptyPeriodUnit.day => 1,
    AdaptyPeriodUnit.week => 7,
    AdaptyPeriodUnit.month => 30,
    AdaptyPeriodUnit.year => 365,
    AdaptyPeriodUnit.unknown => 1 << 20,
  };
  return unitDays * period.numberOfUnits;
}

/// Покупает продукт и обновляет подписку после вебхука Adapty на сервере.
Future<bool> purchase(MutationTransaction tsx, AdaptyPaywallProduct product) async {
  final result = await Adapty().makePurchase(product: product);
  if (result is! AdaptyPurchaseResultSuccess) return false;
  await _refreshAfterWebhook(tsx);
  return true;
}

Future<void> restorePurchases(MutationTransaction tsx) async {
  await Adapty().restorePurchases();
  await _refreshAfterWebhook(tsx);
}

/// Сервер узнаёт о покупке из вебхука — даём ему немного времени.
Future<void> _refreshAfterWebhook(MutationTransaction tsx) async {
  await Future<void>.delayed(const Duration(seconds: 3));
  await tsx.get(subscriptionProvider.notifier).refresh();
}
