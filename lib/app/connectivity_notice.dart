import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';
import 'package:material_ui/material_ui.dart';

import '../providers/connectivity_provider.dart';
import 'theme.dart';

abstract final class ConnectivityKeys {
  static const offlineBanner = ValueKey('connectivity_offline_banner');
  static const restoredSnackbar = ValueKey('connectivity_restored_snackbar');
}

class ConnectivityNotice extends ConsumerWidget {
  const ConnectivityNotice({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final offline =
        ref.watch(connectivityProvider).value == InternetStatus.disconnected;
    ref.listen(connectivityProvider, (previous, next) {
      if (previous?.value == InternetStatus.disconnected &&
          next.value == InternetStatus.connected) {
        ScaffoldMessenger.of(context)
            .showSnackBar(positiveSnackBar(context, 'Интернет восстановлен', key: ConnectivityKeys.restoredSnackbar));
      }
    });

    return SafeArea(
      top: offline,
      bottom: false,
      left: false,
      right: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (offline)
            Material(
              key: ConnectivityKeys.offlineBanner,
              color: const Color(0xFFB71C1C),
              child: SafeArea(
                top: false,
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Semantics(
                    liveRegion: true,
                    child: const Text(
                      'Нет подключения к интернету',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ),
              ),
            ),
          Expanded(child: child),
        ],
      ),
    );
  }
}
