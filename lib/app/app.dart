import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../providers/vpn_provider.dart';
import 'connectivity_notice.dart';
import 'router.dart';
import 'theme.dart';

class ProxaApp extends ConsumerWidget {
  const ProxaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => _EagerInitialization(
    child: MaterialApp.router(
      title: 'Proxa VPN',
      debugShowCheckedModeBanner: false,
      theme: appTheme,
      darkTheme: appTheme,
      themeMode: .dark,
      routerConfig: ref.watch(routerProvider),
      builder: (_, child) => ConnectivityNotice(child: child!),
    ),
  );
}

/// Сразу поднимает VPN-провайдер, чтобы получить статус уже запущенного туннеля.
class _EagerInitialization extends ConsumerWidget {
  const _EagerInitialization({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(vpnProvider.select((s) => s.connection));
    return child;
  }
}
