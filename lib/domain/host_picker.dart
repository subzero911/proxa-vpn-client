import 'dart:math';

import 'vpn_host.dart';

/// Выбранный пользователем хост, иначе случайный; null — если хостов нет.
/// Хост с "Россия" в имени не выбирается при выборе случайного хоста (только вручную)
VpnHost? pickHost(List<VpnHost> hosts, String? selectedId, Random random) {
  final selectedHost = hosts.where((host) => host.id == selectedId).firstOrNull;
  if (selectedHost != null) return selectedHost;
  final candidates = hosts.where((host) => !host.remark.toLowerCase().contains('россия')).toList();
  return candidates.isEmpty ? null : candidates[random.nextInt(candidates.length)];
}
