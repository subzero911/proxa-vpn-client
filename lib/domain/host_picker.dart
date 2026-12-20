import 'dart:math';

import 'vpn_host.dart';

/// Выбранный пользователем хост, иначе случайный; null — если хостов нет.
VpnHost? pickHost(List<VpnHost> hosts, String? selectedId, Random random) {
  if (hosts.isEmpty) return null;
  return hosts.where((host) => host.id == selectedId).firstOrNull ?? hosts[random.nextInt(hosts.length)];
}
