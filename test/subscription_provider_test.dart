import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxa_vpn_mobile/data/api/api_client.dart';
import 'package:proxa_vpn_mobile/data/api/api_errors.dart';
import 'package:proxa_vpn_mobile/data/api/models/payment_models.dart';
import 'package:proxa_vpn_mobile/data/api/models/subscription_models.dart';
import 'package:proxa_vpn_mobile/domain/subscription_state.dart';
import 'package:proxa_vpn_mobile/providers/core_providers.dart';
import 'package:proxa_vpn_mobile/providers/subscription_provider.dart';

const _link =
    'vless://b831381d-6324-4d53-ad4f-8cda48b30811@nl.example.com:443?security=tls&type=xhttp&path=%2Fxh#NL';

/// Фейковый API: [status] — ответ или ошибка для /status.
class _FakeApi implements ApiClient {
  _FakeApi(this.status_);

  final Object status_;

  @override
  Future<SubscriptionStatus> status(String userId) async => switch (status_) {
    SubscriptionStatus s => s,
    final error => throw error,
  };

  @override
  Future<String?> subscriptionUrl(String userId) async => 'https://panel.example.com/sub/token';

  @override
  Future<String> downloadSubscription(String url) async => _link;

  @override
  Future<void> startTrial(String userId) async {}

  @override
  Future<List<PaymentPlan>> plans() => throw UnimplementedError();

  @override
  Future<PaymentCreated> createPayment(String userId, String planKey) => throw UnimplementedError();

  @override
  Future<PaymentStatus> paymentStatus(String userId, String paymentId) => throw UnimplementedError();
}

Future<SubscriptionState> _load(Object status) {
  final container = ProviderContainer.test(
    overrides: [
      apiClientProvider.overrideWithValue(_FakeApi(status)),
      userIdProvider.overrideWithValue('ios-test'),
    ],
  );
  return container.read(subscriptionProvider.future);
}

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
}
