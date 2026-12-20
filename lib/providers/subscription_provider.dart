import 'package:flutter_riverpod/experimental/mutation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../data/api/api_errors.dart';
import '../domain/subscription_parser.dart';
import '../domain/subscription_state.dart';
import 'core_providers.dart';

part 'subscription_provider.g.dart';

/// Старт триала — состояние кнопки на главном экране.
final startTrialMutation = Mutation<void>();
final retrySubscriptionMutation = Mutation<void>();

/// Не повторяем сетевые ошибки автоматически: повтор только по действию пользователя.
Duration? _noRetry(int retryCount, Object error) => null;

/// Подписка пользователя и список хостов из панели.
@Riverpod(keepAlive: true, retry: _noRetry)
class Subscription extends _$Subscription {
  @override
  Future<SubscriptionState> build() async {
    final api = ref.watch(apiClientProvider);
    final userId = ref.watch(userIdProvider);
    try {
      final status = await api.status(userId);
      if (!status.isActive) return Expired(status.trial);
      final url = await api.subscriptionUrl(userId);
      final hosts = url == null ? const <Never>[] : parseSubscription(await api.downloadSubscription(url));
      return Active(hosts: hosts, expiresAt: status.expiresAt);
    } on UserNotFound {
      return const NoUser();
    } on UserBanned {
      return const Banned();
    }
  }

  Future<void> refresh() async {
    ref.invalidateSelf();
    await future;
  }

  Future<void> startTrial() async {
    await ref.read(apiClientProvider).startTrial(ref.read(userIdProvider));
    await refresh();
  }
}
