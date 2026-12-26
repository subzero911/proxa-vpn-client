import 'dart:io';
import 'dart:math';

import 'package:flutter_riverpod/experimental/mutation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_vless/flutter_vless.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../core/config.dart';
import '../data/api/api_errors.dart';
import '../domain/host_picker.dart';
import '../domain/vpn_host.dart';
import 'selected_host_provider.dart';
import 'subscription_provider.dart';

part 'vpn_provider.g.dart';

/// Подключение/отключение — состояние круглой кнопки.
final toggleVpnMutation = Mutation<void>();
final pingHostMutation = Mutation<int>();

/// Сохраняет последний замер по стабильному ID хоста между открытиями списка.
final hostPingProvider = Provider.family<MutationState<int>, String>(
  (ref, hostId) => ref.watch(pingHostMutation(hostId)),
);

/// Состояние VPN-соединения.
class VpnState {
  const VpnState({
    this.connection = VlessConnectionState.disconnected,
    this.activeHost,
    this.duration = 0,
  });

  final VlessConnectionState connection;

  /// Хост последнего подключения.
  final VpnHost? activeHost;

  /// Длительность сессии в секундах.
  final int duration;

  bool get isConnected => connection == VlessConnectionState.connected;

  bool get isBusy =>
      connection == VlessConnectionState.connecting || connection == VlessConnectionState.disconnecting;

  bool get isOn => isConnected || connection == VlessConnectionState.connecting;

  VpnState copyWith({VlessConnectionState? connection, VpnHost? activeHost, int? duration}) => VpnState(
    connection: connection ?? this.connection,
    activeHost: activeHost ?? this.activeHost,
    duration: duration ?? this.duration,
  );
}

/// Управляет нативным VPN через flutter_vless.
@Riverpod(keepAlive: true)
class Vpn extends _$Vpn {
  late FlutterVless _vless;
  late Future<void> _initialized;
  final _random = Random();

  @override
  VpnState build() {
    _vless = FlutterVless(onStatusChanged: _onStatus);
    _initialized = _vless.initializeVless(
      providerBundleIdentifier: AppConfig.appBundleId,
      groupIdentifier: AppConfig.appGroup,
    );
    return const VpnState();
  }

  void _onStatus(VlessStatus status) {
    state = state.copyWith(connection: status.connectionState, duration: status.duration);
  }

  /// ВКЛ/ВЫКЛ: подключается к выбранному хосту или к случайному.
  Future<void> toggle() async {
    if (state.isOn) return disconnect();
    final hosts = ref.read(subscriptionProvider).value?.hosts ?? const [];
    final host = pickHost(hosts, ref.read(selectedHostProvider), _random);
    if (host != null) await connect(host);
  }

  Future<int> ping(VpnHost host) async {
    // Нативный Xray ставит проверки в очередь. TCP-порты проверяем напрямую.
    if (host.tcpEndpoint case final endpoint?) {
      final timer = Stopwatch()..start();
      final socket = await Socket.connect(endpoint.address, endpoint.port, timeout: const Duration(seconds: 15));
      timer.stop();
      socket.destroy();
      return timer.elapsedMilliseconds;
    }
    await _initialized;
    return _vless.getServerDelay(config: host.config);
  }

  Future<void> connect(VpnHost host) async {
    await _initialized;
    if (!await ref.read(subscriptionProvider.notifier).ensureActive()) {
      throw const SubscriptionInactive();
    }
    if (!await _vless.requestPermission()) return;
    state = state.copyWith(connection: VlessConnectionState.connecting, activeHost: host, duration: 0);
    await _vless.startVless(remark: host.remark, config: host.config);
  }

  Future<void> disconnect() async {
    await _initialized;
    await _vless.stopVless();
  }

  /// Переподключение на другой хост.
  Future<void> switchTo(VpnHost host) async {
    await disconnect();
    await connect(host);
  }
}
