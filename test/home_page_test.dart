import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:proxa_vpn_mobile/app/theme.dart';
import 'package:proxa_vpn_mobile/data/api/models/subscription_models.dart';
import 'package:proxa_vpn_mobile/domain/subscription_state.dart';
import 'package:proxa_vpn_mobile/features/home/home_page.dart';
import 'package:proxa_vpn_mobile/providers/selected_host_provider.dart';
import 'package:proxa_vpn_mobile/providers/subscription_provider.dart';
import 'package:proxa_vpn_mobile/providers/vpn_provider.dart';

class _FakeVpn extends Vpn {
  @override
  VpnState build() => const VpnState();
}

class _FakeSelectedHost extends SelectedHost {
  @override
  String? build() => null;
}

class _ErrorSubscription extends Subscription {
  _ErrorSubscription(this.onBuild);

  final void Function() onBuild;

  @override
  Future<SubscriptionState> build() async {
    onBuild();
    throw DioException(requestOptions: RequestOptions(), type: DioExceptionType.connectionTimeout);
  }
}

class _StaticSubscription extends Subscription {
  _StaticSubscription(this.value);

  final SubscriptionState value;

  @override
  Future<SubscriptionState> build() async => value;
}

Future<void> _pumpHome(WidgetTester tester, SubscriptionState state) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        vpnProvider.overrideWith(_FakeVpn.new),
        selectedHostProvider.overrideWith(_FakeSelectedHost.new),
        subscriptionProvider.overrideWith(() => _StaticSubscription(state)),
      ],
      child: MaterialApp(theme: appTheme, home: const HomePage()),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('главный экран центрирован, повтор перезапрашивает подписку', (tester) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var attempts = 0;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          vpnProvider.overrideWith(_FakeVpn.new),
          selectedHostProvider.overrideWith(_FakeSelectedHost.new),
          subscriptionProvider.overrideWith(() => _ErrorSubscription(() => attempts++)),
        ],
        child: MaterialApp(theme: appTheme, home: const HomePage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(attempts, 1);
    expect(find.text('/* PROXA VPN */'), findsOneWidget);
    expect(find.text('Повторить'), findsOneWidget);
    expect(tester.getCenter(find.byType(OutlinedButton)).dx, moreOrLessEquals(393 / 2));

    await tester.tap(find.text('Повторить'));
    await tester.pumpAndSettle();

    expect(attempts, 2);
  });

  testWidgets('без пользователя доступны триал и оплата', (tester) async {
    await _pumpHome(tester, const NoUser());

    expect(find.text('Начать пробный период'), findsOneWidget);
    expect(find.text('Оформить подписку'), findsOneWidget);
  });

  testWidgets('использованный триал: только оплата, кулдаун игнорируется', (tester) async {
    final now = DateTime.now();
    for (final inCooldown in [false, true]) {
      await _pumpHome(
        tester,
        Expired(
          TrialInfo(
            isActive: false,
            inCooldown: inCooldown,
            trialEndsAt: now.subtract(const Duration(days: 1)),
            cooldownEndsAt: inCooldown ? now.add(const Duration(days: 5)) : null,
          ),
        ),
      );

      expect(find.text('Пробный период закончился'), findsOneWidget);
      expect(find.text('Начать пробный период'), findsNothing);
      expect(find.text('Оформить подписку'), findsOneWidget);
    }
  });

  testWidgets('активный триал при Expired: кнопка триала доступна для восстановления', (tester) async {
    await _pumpHome(
      tester,
      Expired(
        TrialInfo(
          isActive: true,
          inCooldown: false,
          trialEndsAt: DateTime.now().add(const Duration(days: 2)),
        ),
      ),
    );

    expect(find.text('Начать пробный период'), findsOneWidget);
    expect(find.text('Пробный период закончился'), findsNothing);
  });
}
