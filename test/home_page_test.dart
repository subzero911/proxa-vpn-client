import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mockito/mockito.dart';
import 'package:proxa_vpn_mobile/app/theme.dart';
import 'package:proxa_vpn_mobile/data/api/models/subscription_models.dart';
import 'package:proxa_vpn_mobile/data/notification_permission.dart';
import 'package:proxa_vpn_mobile/data/storage/app_storage.dart';
import 'package:proxa_vpn_mobile/domain/subscription_state.dart';
import 'package:proxa_vpn_mobile/domain/vpn_host.dart';
import 'package:proxa_vpn_mobile/features/home/home_page.dart';
import 'package:proxa_vpn_mobile/providers/core_providers.dart';
import 'package:proxa_vpn_mobile/providers/selected_host_provider.dart';
import 'package:proxa_vpn_mobile/providers/subscription_provider.dart';
import 'package:proxa_vpn_mobile/providers/vpn_provider.dart';

import 'support/mocks.mocks.dart';

class _FakeVpn extends Vpn {
  @override
  VpnState build() => const VpnState();
}

class _RecordingVpn extends Vpn {
  _RecordingVpn(this.onToggle);

  final void Function() onToggle;

  @override
  VpnState build() => const VpnState();

  @override
  Future<void> toggle() async {
    onToggle();
  }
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

const _host = VpnHost(id: 'h1', remark: 'Test host', protocol: 'VLESS', config: '{}');

Future<void> _pumpHome(WidgetTester tester, SubscriptionState state, {Vpn? vpn, AppStorage? storage, NotificationPermission? notifications}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        vpnProvider.overrideWith(() => vpn ?? _FakeVpn()),
        selectedHostProvider.overrideWith(_FakeSelectedHost.new),
        subscriptionProvider.overrideWith(() => _StaticSubscription(state)),
        appStorageProvider.overrideWithValue(storage ?? MockAppStorage()),
        notificationPermissionProvider.overrideWithValue(notifications ?? MockNotificationPermission()),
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

  testWidgets('первое подключение: сначала пояснение разрешения VPN, затем toggle', (tester) async {
    final storage = MockAppStorage();
    when(storage.vpnPrimerShown).thenReturn(false);
    when(storage.setVpnPrimerShown()).thenAnswer((_) async {});
    var toggles = 0;
    final vpn = _RecordingVpn(() => toggles++);

    await _pumpHome(tester, const Active(hosts: [_host]), vpn: vpn, storage: storage);

    await tester.tap(find.byType(OutlinedButton));
    await tester.pumpAndSettle();

    expect(find.text('Разрешение VPN'), findsOneWidget);
    expect(toggles, 0);

    await tester.tap(find.text('Продолжить'));
    await tester.pumpAndSettle();

    verify(storage.setVpnPrimerShown()).called(1);
    expect(toggles, 1);
  });

  testWidgets('праймер уже показан: подключение сразу, без диалога', (tester) async {
    final storage = MockAppStorage();
    when(storage.vpnPrimerShown).thenReturn(true);
    var toggles = 0;
    final vpn = _RecordingVpn(() => toggles++);

    await _pumpHome(tester, const Active(hosts: [_host]), vpn: vpn, storage: storage);

    await tester.tap(find.byType(OutlinedButton));
    await tester.pumpAndSettle();

    expect(find.text('Разрешение VPN'), findsNothing);
    expect(toggles, 1);
    verifyNever(storage.setVpnPrimerShown());
  });

  testWidgets('закрытие праймера без подтверждения: подключения нет', (tester) async {
    final storage = MockAppStorage();
    when(storage.vpnPrimerShown).thenReturn(false);
    var toggles = 0;
    final vpn = _RecordingVpn(() => toggles++);

    await _pumpHome(tester, const Active(hosts: [_host]), vpn: vpn, storage: storage);

    await tester.tap(find.byType(OutlinedButton));
    await tester.pumpAndSettle();
    expect(find.text('Разрешение VPN'), findsOneWidget);

    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    expect(find.text('Разрешение VPN'), findsNothing);
    expect(toggles, 0);
    verifyNever(storage.setVpnPrimerShown());
  });

  testWidgets('первое подключение на Android: сначала уведомления, затем VPN', (tester) async {
    final storage = MockAppStorage();
    when(storage.notificationPrimerShown).thenReturn(false);
    when(storage.vpnPrimerShown).thenReturn(false);
    final notifications = MockNotificationPermission();
    when(notifications.needsRequest).thenAnswer((_) async => true);
    var toggles = 0;
    final vpn = _RecordingVpn(() => toggles++);

    await _pumpHome(
      tester,
      const Active(hosts: [_host]),
      vpn: vpn,
      storage: storage,
      notifications: notifications,
    );

    await tester.tap(find.byType(OutlinedButton));
    await tester.pumpAndSettle();

    expect(find.text('Уведомления'), findsOneWidget);
    verifyNever(notifications.request());

    await tester.tap(find.text('Продолжить'));
    await tester.pumpAndSettle();

    verify(notifications.request()).called(1);
    verify(storage.setNotificationPrimerShown()).called(1);
    expect(find.text('Разрешение VPN'), findsOneWidget);
    expect(toggles, 0);

    await tester.tap(find.text('Продолжить'));
    await tester.pumpAndSettle();

    expect(toggles, 1);
  });

  testWidgets('уведомления уже выданы или не нужны: диалога про уведомления нет', (tester) async {
    final storage = MockAppStorage();
    when(storage.vpnPrimerShown).thenReturn(true);
    final notifications = MockNotificationPermission();
    when(notifications.needsRequest).thenAnswer((_) async => false);

    await _pumpHome(tester, const Active(hosts: [_host]), storage: storage, notifications: notifications);

    await tester.tap(find.byType(OutlinedButton));
    await tester.pumpAndSettle();

    expect(find.text('Уведомления'), findsNothing);
    verifyNever(notifications.request());
  });
}
