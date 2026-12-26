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

Map<String, dynamic> _vlessOutbound({required String network, required String security}) => {
  'tag': 'proxy',
  'protocol': 'vless',
  'settings': {
    'vnext': [
      {
        'address': '1.2.3.4',
        'port': 443,
        'users': [
          {'id': _uuid, 'encryption': 'none'},
        ],
      },
    ],
  },
  'streamSettings': {
    'network': network,
    'security': security,
    if (security == 'reality')
      'realitySettings': {
        'serverName': 'www.google.com',
        'fingerprint': 'chrome',
        'publicKey': 'SbVKOEMjK0sIlbwg4akyBg5mL5KZwwB-ed4eEE7YnRc',
        'shortId': 'ab12',
      }
    else
      'tlsSettings': {'serverName': 'nl.example.com'},
    if (network == 'xhttp') 'xhttpSettings': {'path': '/xh', 'mode': 'auto'},
  },
};

Map<String, dynamic> _xrayJson(String remark, Map<String, dynamic> proxy) => {
  'remarks': remark,
  'observatory': {'probeUrl': 'https://www.gstatic.com/generate_204'},
  'outbounds': [
    proxy,
    {'tag': 'direct', 'protocol': 'freedom'},
  ],
};

void main() {
  group('parseSubscription', () {
    test('разбирает base64-подписку с Reality, XHTTP и Hysteria2', () {
      final payload = base64.encode(utf8.encode([_reality, _xhttp, _hysteria2].join('\n')));

      final hosts = parseSubscription(payload);

      expect(hosts.map((h) => h.remark), ['DE Reality', 'NL XHTTP', 'FI Hy2']);
      expect(hosts.map((h) => h.details), ['VLESS · TCP · Reality', 'VLESS · XHTTP · TLS', 'Hysteria2 · TLS']);
      expect(hosts.every((h) => jsonDecode(h.config) is Map), isTrue);
      expect(hosts[0].tcpEndpoint, (address: '1.2.3.4', port: 443));
      expect(hosts[1].tcpEndpoint, (address: 'nl.example.com', port: 443));
      expect(hosts[2].tcpEndpoint, isNull);
    });

    test('Xray JSON от панели: массив конфигов, «://» внутри JSON не мешает', () {
      final payload = jsonEncode([
        _xrayJson('Швеция', _vlessOutbound(network: 'tcp', security: 'reality')),
        _xrayJson('Израиль XHTTP', _vlessOutbound(network: 'xhttp', security: 'tls')),
      ]);

      final hosts = parseSubscription(payload);

      expect(hosts.map((h) => h.remark), ['Швеция', 'Израиль XHTTP']);
      expect(hosts.map((h) => h.details), ['VLESS · TCP · Reality', 'VLESS · XHTTP · TLS']);
      expect(hosts.map((h) => h.id).toSet().length, 2);
    });

    test('адрес и порт сервера не попадают в описание хоста', () {
      final host = parseSubscription(_reality).single;

      expect(host.details, isNot(contains('1.2.3.4')));
      expect(host.details, isNot(contains('443')));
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
