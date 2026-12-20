import 'package:flutter_vless/flutter_vless.dart';

/// Хост из подписки, готовый к подключению.
class VpnHost {
  const VpnHost({
    required this.id,
    required this.remark,
    required this.protocol,
    required this.address,
    required this.port,
    required this.config,
  });

  factory VpnHost.fromVless(FlutterVlessURL parsed) {
    final separator = parsed.url.indexOf('://');
    final protocol = separator > 0 ? parsed.url.substring(0, separator).toLowerCase() : 'xray';
    final address = parsed.address;
    final port = parsed.port;
    final remark = parsed.remark.isEmpty ? '$address:$port' : parsed.remark;
    return VpnHost(
      id: '$protocol|$address|$port|$remark',
      remark: remark,
      protocol: protocol == 'hy2' ? 'hysteria2' : protocol,
      address: address,
      port: port,
      config: parsed.getFullConfiguration(),
    );
  }

  /// Стабильный идентификатор для сохранения выбора между запусками.
  final String id;
  final String remark;
  final String protocol;
  final String address;
  final int port;

  /// Полный Xray JSON для startVless.
  final String config;
}
