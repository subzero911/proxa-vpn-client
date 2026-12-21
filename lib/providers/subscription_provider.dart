import 'package:flutter_riverpod/experimental/mutation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../core/retry.dart';
import '../data/analytics.dart';
import '../data/api/api_errors.dart';
import '../domain/subscription_parser.dart';
import '../domain/subscription_state.dart';
import 'core_providers.dart';

part 'subscription_provider.g.dart';

/// Старт триала — состояние кнопки на главном экране.
final startTrialMutation = Mutation<void>();
final retrySubscriptionMutation = Mutation<void>();

/// Подписка пользователя и список хостов из панели.
@Riverpod(keepAlive: true, retry: noRetry)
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

  /// Проверяет актуальный статус перед подключением VPN.
  /// При неактивной подписке обновляет состояние и возвращает false.
  Future<bool> ensureActive() async {
    try {
      final status = await ref.read(apiClientProvider).status(ref.read(userIdProvider));
      if (status.isActive) return true;
    } on UserNotFound {
      // состояние обновится через refresh ниже
    } on UserBanned {
      // состояние обновится через refresh ниже
    }
    await refresh();
    return false;
  }

  Future<void> startTrial() async {
    final analytics = ref.read(analyticsProvider);
    analytics.capture(AnalyticsEvents.trialRequested);
    try {
      await ref.read(apiClientProvider).startTrial(ref.read(userIdProvider));
      await refresh();
      final expiresAt = switch (state.value) {
        Active(:final expiresAt) => expiresAt,
        _ => null,
      };
      analytics.capture(AnalyticsEvents.trialActivated, {'expires_at': expiresAt?.toIso8601String()});
    } on TrialCooldown catch (error) {
      analytics.capture(AnalyticsEvents.trialCooldownHit, {'cooldown_ends_at': error.endsAt?.toIso8601String()});
      rethrow;
    } on TrialAlreadyUsed {
      analytics.capture(AnalyticsEvents.trialAlreadyUsed);
      rethrow;
    } catch (error) {
      analytics.capture(AnalyticsEvents.trialFailed, {'error_type': '${error.runtimeType}'});
      rethrow;
    }
  }
}
