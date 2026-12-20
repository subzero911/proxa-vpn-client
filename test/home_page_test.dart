import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:proxa_vpn_mobile/app/theme.dart';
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
    throw DioException(
      requestOptions: RequestOptions(),
      type: DioExceptionType.connectionTimeout,
    );
  }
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
    expect(find.text('PROXA // VPN'), findsOneWidget);
    expect(find.text('Повторить'), findsOneWidget);
    expect(tester.getCenter(find.byType(OutlinedButton)).dx, moreOrLessEquals(393 / 2));

    await tester.tap(find.text('Повторить'));
    await tester.pumpAndSettle();

    expect(attempts, 2);
  });
}
