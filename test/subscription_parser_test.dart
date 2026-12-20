import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:proxa_vpn_mobile/domain/subscription_parser.dart';

const _uuid = 'b831381d-6324-4d53-ad4f-8cda48b30811';

const _reality =
    'vless://$_uuid@1.2.3.4:443?security=reality&sni=www.google.com&fp=chrome'
    '&pbk=SbVKOEMjK0sIlbwg4akyBg5mL5KZwwB-ed4eEE7YnRc&sid=ab12&type=tcp&flow=xtls-rprx-vision#DE%20Reality';
const _xhttp =
    'vless://$_uuid@nl.example.com:443?security=tls&sni=nl.example.com&type=xhttp&path=%2Fxh&mode=auto#NL%20XHTTP';
const _hysteria2 = 'hysteria2://secret@5.6.7.8:8443?sni=hy.example.com&insecure=0#FI%20Hy2';

void main() {
  group('parseSubscription', () {
    test('разбирает base64-подписку с Reality, XHTTP и Hysteria2', () {
      final payload = base64.encode(utf8.encode([_reality, _xhttp, _hysteria2].join('\n')));

      final hosts = parseSubscription(payload);

      expect(hosts.map((h) => h.remark), ['DE Reality', 'NL XHTTP', 'FI Hy2']);
      expect(hosts.map((h) => h.protocol), ['vless', 'vless', 'hysteria2']);
      expect(hosts.map((h) => h.address), ['1.2.3.4', 'nl.example.com', '5.6.7.8']);
      expect(hosts.every((h) => jsonDecode(h.config) is Map), isTrue);
    });

    test('plain-ссылки без base64 тоже разбираются', () {
      expect(parseSubscription('$_reality\r\n$_hysteria2\n').length, 2);
    });

    test('битые и неподдерживаемые строки пропускаются', () {
      final payload = ['vless://broken', 'garbage line', 'wireguard://x@y:1#w', _xhttp].join('\n');

      expect(parseSubscription(payload).map((h) => h.remark), ['NL XHTTP']);
    });

    test('id хоста стабилен между разборами', () {
      expect(parseSubscription(_reality).single.id, parseSubscription(_reality).single.id);
    });

    test('пустая или мусорная подписка — пустой список', () {
      expect(parseSubscription(''), isEmpty);
      expect(parseSubscription('not a subscription'), isEmpty);
    });
  });
}
