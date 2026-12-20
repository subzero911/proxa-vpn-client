import 'dart:convert';

import 'package:flutter_vless/flutter_vless.dart';

import 'vpn_host.dart';

/// Разбирает содержимое подписки (Xray JSON, base64 или plain-ссылки) в список хостов.
/// Битые и неподдерживаемые строки пропускаются, чтобы не терять остальные хосты.
List<VpnHost> parseSubscription(String payload) {
  final text = _decodeIfBase64(payload.trim());
  final isJson = text.startsWith('{') || text.startsWith('[');
  final hosts = isJson
      ? const <VpnHost>[]
      : text
            .split(RegExp(r'[\r\n]+'))
            .map((line) => line.trim())
            .where((line) => line.contains('://'))
            .map(_tryParse)
            .nonNulls
            .toList();
  if (hosts.isNotEmpty) return hosts;

  // Не ссылки: Xray JSON и другие форматы разбирает сам плагин.
  try {
    return FlutterVless.parseMany(text).map(VpnHost.fromVless).toList();
  } on Object {
    return const [];
  }
}

/// Протоколы, у которых UUID/пароль передаётся в userinfo ссылки.
const _credentialSchemes = {'vless', 'trojan', 'hysteria2', 'hy2'};

VpnHost? _tryParse(String line) {
  final uri = Uri.tryParse(line);
  if (uri == null || (_credentialSchemes.contains(uri.scheme.toLowerCase()) && uri.userInfo.isEmpty)) {
    return null;
  }
  try {
    return VpnHost.fromVless(FlutterVless.parseFromURL(line));
  } on Object {
    return null;
  }
}

String _decodeIfBase64(String input) {
  if (input.contains('://')) return input;
  var normalized = input.replaceAll(RegExp(r'\s+'), '').replaceAll('-', '+').replaceAll('_', '/');
  if (normalized.length % 4 != 0) normalized += '=' * (4 - normalized.length % 4);
  try {
    return utf8.decode(base64.decode(normalized), allowMalformed: true);
  } on FormatException {
    return input;
  }
}
