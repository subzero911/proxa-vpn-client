import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';
import 'package:material_ui/material_ui.dart';
import 'package:proxa_vpn_mobile/app/connectivity_notice.dart';
import 'package:proxa_vpn_mobile/app/theme.dart';
import 'package:proxa_vpn_mobile/providers/connectivity_provider.dart';

void main() {
  for (final initialStatus in InternetStatus.values) {
    testWidgets('connectivity notice starting $initialStatus', (tester) async {
      final statuses = StreamController<InternetStatus>();
      addTearDown(statuses.close);
      const pageKey = ValueKey('page');

      await tester.pumpWidget(
        ProviderScope(
          overrides: [connectivityProvider.overrideWith((_) => statuses.stream)],
          child: MaterialApp(
            theme: appTheme,
            builder: (_, child) => ConnectivityNotice(child: child!),
            home: const Scaffold(body: SizedBox(key: pageKey)),
          ),
        ),
      );

      final offline = find.byKey(ConnectivityKeys.offlineBanner);
      final restored = find.byKey(ConnectivityKeys.restoredSnackbar);
      final page = tester.element(find.byKey(pageKey));
      expect(offline, findsNothing);
      expect(restored, findsNothing);

      statuses.add(initialStatus);
      await tester.pumpAndSettle();
      expect(restored, findsNothing);
      if (initialStatus == InternetStatus.connected) {
        expect(offline, findsNothing);
        statuses.add(InternetStatus.disconnected);
        await tester.pumpAndSettle();
      }

      expect(offline, findsOneWidget);
      await tester.pump(const Duration(seconds: 10));
      expect(offline, findsOneWidget);
      expect(tester.element(find.byKey(pageKey)), same(page));

      statuses.add(InternetStatus.connected);
      await tester.pumpAndSettle();
      expect(offline, findsNothing);
      expect(restored, findsOneWidget);
      final snackBar = tester.widget<SnackBar>(find.byType(SnackBar));
      expect(snackBar.backgroundColor, appTheme.colorScheme.primary);
      expect((snackBar.content as Text).style?.color, appTheme.colorScheme.onPrimary);

      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(restored, findsNothing);
    });
  }
}
