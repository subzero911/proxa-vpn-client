import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:proxa_vpn_mobile/data/analytics.dart';
import 'package:proxa_vpn_mobile/data/api/api_errors.dart';
import 'package:proxa_vpn_mobile/data/api/models/subscription_models.dart';
import 'package:proxa_vpn_mobile/domain/subscription_state.dart';
import 'package:proxa_vpn_mobile/providers/core_providers.dart';
import 'package:proxa_vpn_mobile/providers/subscription_provider.dart';

import 'support/analytics_verify.dart';
import 'support/mocks.mocks.dart';

const _link = 'vless://b831381d-6324-4d53-ad4f-8cda48b30811@nl.example.com:443?security=tls&type=xhttp&path=%2Fxh#NL';

Future<SubscriptionState> _load(Object status) {
  final api = MockApiClient();
  when(api.status(any)).thenAnswer((_) async {
    if (status is SubscriptionStatus) return status;
    throw status;
  });
  when(api.subscriptionUrl(any)).thenAnswer((_) async => 'https://panel.example.com/sub/token');
  when(api.downloadSubscription(any)).thenAnswer((_) async => _link);
  final container = ProviderContainer.test(
    overrides: [apiClientProvider.overrideWithValue(api), userIdProvider.overrideWithValue('ios-test')],
  );
  return container.read(subscriptionProvider.future);
}

ProviderContainer _trialContainer(MockApiClient api, MockAnalytics analytics) => ProviderContainer.test(
  overrides: [
    apiClientProvider.overrideWithValue(api),
    userIdProvider.overrideWithValue('ios-test'),
    analyticsProvider.overrideWithValue(analytics),
  ],
);

void main() {
  test('404 → NoUser', () async {
    expect(await _load(const UserNotFound()), isA<NoUser>());
  });

  test('403 user_banned → Banned', () async {
    expect(await _load(const UserBanned()), isA<Banned>());
  });

  test('истёкшая подписка в кулдауне → Expired с датой кулдауна', () async {
    final cooldown = DateTime.utc(2030);
    final state = await _load(
      SubscriptionStatus(
        isActive: false,
        trial: TrialInfo(isActive: false, inCooldown: true, cooldownEndsAt: cooldown),
      ),
    );

    expect(state, isA<Expired>().having((s) => s.trial?.cooldownEndsAt, 'cooldownEndsAt', cooldown));
  });

  test('активная подписка → Active с хостами из панели', () async {
    final state = await _load(SubscriptionStatus(isActive: true, expiresAt: DateTime.utc(2030)));

    expect(state, isA<Active>());
    expect(state.hosts.single.remark, 'NL');
  });

  test('JSON /status сервера разбирается в модель', () {
    final status = SubscriptionStatus.fromJson({
      'user_id': 'ios-test',
      'is_active': false,
      'expires_at': null,
      'days_left': null,
      'data_used_gb': 0.0,
      'trial': {
        'is_active': false,
        'trial_ends_at': '2026-12-20T10:00:00+00:00',
        'cooldown_ends_at': '2026-12-21T10:00:00+00:00',
        'in_cooldown': true,
      },
    });

    expect(status.trial?.inCooldown, isTrue);
    expect(status.trial?.cooldownEndsAt, DateTime.utc(2026, 12, 21, 10));
  });

  group('ensureActive', () {
    ProviderContainer activeContainer(MockApiClient api) => ProviderContainer.test(
      overrides: [apiClientProvider.overrideWithValue(api), userIdProvider.overrideWithValue('ios-test')],
    );

    test('активная подписка → true, состояние не перезагружается', () async {
      final api = MockApiClient();
      when(api.status(any)).thenAnswer((_) async => const SubscriptionStatus(isActive: true));
      when(api.subscriptionUrl(any)).thenAnswer((_) async => 'https://panel.example.com/sub/token');
      when(api.downloadSubscription(any)).thenAnswer((_) async => _link);
      final container = activeContainer(api);
      await container.read(subscriptionProvider.future);

      expect(await container.read(subscriptionProvider.notifier).ensureActive(), isTrue);
      verify(api.status('ios-test')).called(2);
      verify(api.subscriptionUrl(any)).called(1);
      verify(api.downloadSubscription(any)).called(1);
    });

    test('подписка истекла → false и состояние обновлено до Expired', () async {
      var active = true;
      final api = MockApiClient();
      when(api.status(any)).thenAnswer((_) async => SubscriptionStatus(isActive: active));
      when(api.subscriptionUrl(any)).thenAnswer((_) async => 'https://panel.example.com/sub/token');
      when(api.downloadSubscription(any)).thenAnswer((_) async => _link);
      final container = activeContainer(api);
      await container.read(subscriptionProvider.future);
      expect(container.read(subscriptionProvider).value, isA<Active>());

      active = false;
      expect(await container.read(subscriptionProvider.notifier).ensureActive(), isFalse);
      expect(container.read(subscriptionProvider).value, isA<Expired>());
    });

    test('404 → false и состояние обновлено до NoUser', () async {
      final api = MockApiClient();
      when(api.status(any)).thenAnswer((_) async => throw const UserNotFound());
      final container = activeContainer(api);
      await container.read(subscriptionProvider.future);
      expect(container.read(subscriptionProvider).value, isA<NoUser>());

      expect(await container.read(subscriptionProvider.notifier).ensureActive(), isFalse);
      expect(container.read(subscriptionProvider).value, isA<NoUser>());
    });
  });

  group('аналитика триала', () {
    test('успешный запуск отправляет trial_requested и trial_activated', () async {
      final expiresAt = DateTime.utc(2030, 1, 7);
      final api = MockApiClient();
      var statusCalls = 0;
      when(api.status(any)).thenAnswer(
        (_) async => statusCalls++ == 0
            ? const SubscriptionStatus(isActive: false)
            : SubscriptionStatus(isActive: true, expiresAt: expiresAt),
      );
      when(api.subscriptionUrl(any)).thenAnswer((_) async => 'https://panel.example.com/sub/token');
      when(api.downloadSubscription(any)).thenAnswer((_) async => _link);
      when(api.startTrial(any)).thenAnswer((_) async {});
      final analytics = MockAnalytics();
      final container = _trialContainer(api, analytics);
      await container.read(subscriptionProvider.future);

      await container.read(subscriptionProvider.notifier).startTrial();

      verify(api.startTrial('ios-test')).called(1);
      verifyAnalyticsEvent(analytics, AnalyticsEvents.trialRequested);
      expect(verifyAnalyticsEventProperties(analytics, AnalyticsEvents.trialActivated), {
        'expires_at': expiresAt.toIso8601String(),
      });
    });

    test('кулдаун отправляет trial_cooldown_hit с датой', () async {
      final cooldown = DateTime.utc(2030, 2);
      final api = MockApiClient();
      when(api.status(any)).thenAnswer((_) async => const SubscriptionStatus(isActive: false));
      when(api.startTrial(any)).thenAnswer((_) async => throw TrialCooldown(cooldown));
      final analytics = MockAnalytics();
      final container = _trialContainer(api, analytics);
      await container.read(subscriptionProvider.future);

      await expectLater(container.read(subscriptionProvider.notifier).startTrial(), throwsA(isA<TrialCooldown>()));

      verifyAnalyticsEvent(analytics, AnalyticsEvents.trialRequested);
      expect(verifyAnalyticsEventProperties(analytics, AnalyticsEvents.trialCooldownHit), {
        'cooldown_ends_at': cooldown.toIso8601String(),
      });
    });

    test('использованный триал отправляет trial_already_used', () async {
      final api = MockApiClient();
      when(api.status(any)).thenAnswer((_) async => const SubscriptionStatus(isActive: false));
      when(api.startTrial(any)).thenAnswer((_) async => throw const TrialAlreadyUsed());
      final analytics = MockAnalytics();
      final container = _trialContainer(api, analytics);
      await container.read(subscriptionProvider.future);

      await expectLater(container.read(subscriptionProvider.notifier).startTrial(), throwsA(isA<TrialAlreadyUsed>()));

      verifyAnalyticsEvent(analytics, AnalyticsEvents.trialRequested);
      verifyAnalyticsEvent(analytics, AnalyticsEvents.trialAlreadyUsed);
    });
  });
}
