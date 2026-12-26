import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_riverpod/experimental/mutation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/errors.dart';
import '../../domain/vpn_host.dart';
import '../../providers/selected_host_provider.dart';
import '../../providers/subscription_provider.dart';
import '../../providers/vpn_provider.dart';

class HostsPage extends ConsumerWidget {
  const HostsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hosts = ref.watch(subscriptionProvider.select((s) => s.value?.hosts ?? const <VpnHost>[]));
    final pings = {for (final host in hosts) host: ref.watch(hostPingProvider(host.id))};
    final busy = pings.values.any((ping) => ping is MutationPending);

    return Scaffold(
      appBar: AppBar(
        title: Text('СЕРВЕРЫ', style: mono(Theme.of(context).textTheme.titleLarge)),
        actions: [
          IconButton(
            tooltip: 'Проверить пинг серверов',
            icon: const Icon(Icons.bolt),
            onPressed: busy || hosts.isEmpty ? null : () => _pingHosts(ref, hosts),
          ),
        ],
      ),
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
        slivers: [
          CupertinoSliverRefreshControl(onRefresh: () => ref.read(subscriptionProvider.notifier).refresh()),
          SliverList.list(
            children: [
              const _AutoTile(),
              const Divider(height: 1),
              for (final host in hosts) _HostTile(host: host, ping: pings[host]!),
              if (hosts.isEmpty)
                const Padding(
                  padding: .all(32),
                  child: Text('Нет доступных серверов', textAlign: .center),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

Future<void> _pingHosts(WidgetRef ref, List<VpnHost> hosts) async {
  final route = ModalRoute.of(ref.context);
  final nativeHosts = hosts.where((host) => host.tcpEndpoint == null);

  // На iOS у Xray одна очередь для проверок и управления VPN.
  // Передаём следующую проверку только пока список открыт.
  Future<void> pingNativeHosts() async {
    for (final host in nativeHosts) {
      if (!ref.context.mounted || route?.isCurrent == false) return;
      if (ref.read(subscriptionProvider).value?.hosts != hosts) return;
      await runMutation(pingHostMutation(host.id), ref, (tsx) => tsx.get(vpnProvider.notifier).ping(host));
    }
  }

  await Future.wait([
    for (final host in hosts)
      if (host.tcpEndpoint != null)
        runMutation(pingHostMutation(host.id), ref, (tsx) => tsx.get(vpnProvider.notifier).ping(host)),
    pingNativeHosts(),
  ]);
}

/// Сохраняет выбор и, если VPN включён, переподключается на выбранный хост.
void _select(BuildContext context, WidgetRef ref, VpnHost? host) {
  ref.read(selectedHostProvider.notifier).select(host?.id);
  final vpn = ref.read(vpnProvider);
  if (host != null && vpn.isOn && vpn.activeHost?.id != host.id) {
    runMutation(toggleVpnMutation, ref, (tsx) => tsx.get(vpnProvider.notifier).switchTo(host));
  }
  context.pop();
}

class _AutoTile extends ConsumerWidget {
  const _AutoTile();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAuto = ref.watch(selectedHostProvider) == null;
    final scheme = Theme.of(context).colorScheme;

    return ListTile(
      leading: const Icon(Icons.shuffle),
      title: const Text('Авто'),
      subtitle: const Text('случайный сервер при подключении'),
      trailing: isAuto ? Icon(Icons.check, color: scheme.primary) : null,
      onTap: () => _select(context, ref, null),
    );
  }
}

class _HostTile extends ConsumerWidget {
  const _HostTile({required this.host, required this.ping});

  final VpnHost host;
  final MutationState<int> ping;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(selectedHostProvider) == host.id;
    final active = ref.watch(vpnProvider.select((v) => v.isOn && v.activeHost?.id == host.id));
    final scheme = Theme.of(context).colorScheme;

    return ListTile(
      leading: Icon(active ? Icons.bolt : Icons.dns_outlined, color: active ? scheme.primary : null),
      title: Text(host.remark),
      subtitle: Text(
        host.details,
        style: mono(Theme.of(context).textTheme.bodySmall)?.copyWith(color: scheme.onSurfaceVariant),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          if (ping is MutationPending)
            const CupertinoActivityIndicator()
          else if (ping is! MutationIdle)
            Text(switch (ping) {
              MutationSuccess(:final value) when value >= 0 => '$value мс',
              _ => '—',
            }, style: mono(Theme.of(context).textTheme.bodyMedium)),
          if (selected) Icon(Icons.check, color: scheme.primary),
        ],
      ),
      onTap: () => _select(context, ref, host),
    );
  }
}
