import 'dart:convert';

import 'package:flutter_vless/flutter_vless.dart';

/// Служебные outbound'ы Xray, которые не являются удалённым сервером.
const _serviceProtocols = {'freedom', 'blackhole', 'dns', 'loopback'};

/// Хост из подписки, готовый к подключению.
class VpnHost {
  const VpnHost({
    required this.id,
    required this.remark,
    required this.protocol,
    required this.config,
    this.tcpEndpoint,
    this.transport,
    this.security,
  });

  /// Разбирает хост из ссылки или Xray JSON; параметры берутся из итогового Xray-конфига.
  factory VpnHost.fromVless(FlutterVlessURL parsed) {
    final config = parsed.getFullConfiguration();
    final outbound = _proxyOutbound(jsonDecode(config));
    final settings = outbound?['settings'];
    final stream = outbound?['streamSettings'];
    final rawProtocol = '${outbound?['protocol'] ?? 'xray'}'.toLowerCase();
    final server = _server(settings);
    final address = '${server?['address'] ?? ''}';
    final port = '${server?['port'] ?? ''}';
    final endpoint = server == null ? '' : '$address:$port';
    final portNumber = int.tryParse(port);
    final network = stream is Map ? '${stream['network'] ?? 'tcp'}'.toLowerCase() : 'tcp';
    final security = stream is Map ? '${stream['security'] ?? 'none'}'.toLowerCase() : 'none';
    final remark = parsed.remark.isEmpty ? endpoint : parsed.remark;
    final usesTcp = rawProtocol != 'hysteria' &&
        rawProtocol != 'wireguard' &&
        const {'tcp', 'raw', 'ws', 'grpc', 'xhttp', 'splithttp', 'httpupgrade', 'h2', 'http'}.contains(network);
    return VpnHost(
      tcpEndpoint: usesTcp && address.isNotEmpty && portNumber != null && portNumber > 0 && portNumber <= 65535
          ? (address: address, port: portNumber)
          : null,
      id: '$rawProtocol|$endpoint|$remark',
      remark: remark,
      protocol: _protocolLabel(rawProtocol, settings is Map ? settings : const {}),
      transport: rawProtocol == 'hysteria' ? null : _networkLabel(network),
      security: switch (security) {
        'reality' => 'Reality',
        'tls' => 'TLS',
        _ => null,
      },
      config: config,
    );
  }

  /// Стабильный идентификатор для сохранения выбора между запусками.
  final String id;
  final String remark;

  /// Протокол для отображения: VLESS, Hysteria2 и т.д.
  final String protocol;

  /// Транспорт (TCP, XHTTP, WS...); null, если он совпадает с протоколом.
  final String? transport;

  /// Защита канала: Reality или TLS; null, если шифрования транспорта нет.
  final String? security;

  /// Полный Xray JSON для startVless.
  final String config;

  final ({String address, int port})? tcpEndpoint;

  /// Описание без адреса сервера, например `VLESS · TCP · Reality`.
  String get details => [protocol, transport, security].nonNulls.join(' · ');
}

Map<String, dynamic>? _proxyOutbound(Object? config) {
  final outbounds = config is Map ? config['outbounds'] : null;
  if (outbounds is! List) return null;
  return outbounds
      .whereType<Map<String, dynamic>>()
      .where((o) => o['protocol'] is String && !_serviceProtocols.contains(o['protocol']))
      .firstOrNull;
}

Map? _server(Object? settings) {
  if (settings is! Map) return null;
  final servers = settings['vnext'] ?? settings['servers'];
  return servers is List && servers.firstOrNull is Map ? servers.first as Map : settings;
}

String _protocolLabel(String protocol, Map settings) => switch (protocol) {
  'vless' => 'VLESS',
  'vmess' => 'VMess',
  'trojan' => 'Trojan',
  'shadowsocks' => 'Shadowsocks',
  'socks' => 'SOCKS',
  'wireguard' => 'WireGuard',
  'hysteria' => settings['version'] == 2 ? 'Hysteria2' : 'Hysteria',
  _ => protocol.toUpperCase(),
};

String _networkLabel(String network) => switch (network) {
  'tcp' || 'raw' => 'TCP',
  'ws' => 'WS',
  'grpc' => 'gRPC',
  'xhttp' || 'splithttp' => 'XHTTP',
  'httpupgrade' => 'HTTPUpgrade',
  'kcp' || 'mkcp' => 'mKCP',
  'h2' || 'http' => 'HTTP/2',
  _ => network.toUpperCase(),
};
