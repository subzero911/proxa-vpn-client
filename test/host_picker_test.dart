import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:proxa_vpn_mobile/domain/host_picker.dart';
import 'package:proxa_vpn_mobile/domain/vpn_host.dart';

VpnHost _host(String id) => VpnHost(id: id, remark: id, protocol: 'VLESS', config: '{}');

void main() {
  final hosts = [_host('a'), _host('b'), _host('c')];

  test('выбранный хост приоритетнее случайного', () {
    for (var seed = 0; seed < 10; seed++) {
      expect(pickHost(hosts, 'b', Random(seed))?.id, 'b');
    }
  });

  test('без выбора или с неизвестным id — случайный хост из списка', () {
    expect(hosts, contains(pickHost(hosts, null, Random(1))));
    expect(hosts, contains(pickHost(hosts, 'removed', Random(1))));
  });

  const russianHost = VpnHost(id: 'ru', remark: 'Россия — Москва', protocol: 'VLESS', config: '{}');
  final otherHost = _host('de');

  test('Россия в имени исключается из случайного выбора независимо от регистра', () {
    final mixedHosts = [
      russianHost,
      _host('РОССИЯ'),
      _host('россия'),
      otherHost,
    ];
    for (var seed = 0; seed < 10; seed++) {
      expect(pickHost(mixedHosts, null, Random(seed)), same(otherHost));
      expect(pickHost(mixedHosts, 'removed', Random(seed)), same(otherHost));
    }
  });

  test('российский хост можно выбрать вручную', () {
    expect(pickHost([russianHost, otherHost], 'ru', Random(1)), same(russianHost));
  });

  test('только российские хосты без ручного выбора — null', () {
    expect(pickHost([russianHost], null, Random(1)), isNull);
    expect(pickHost([russianHost], 'removed', Random(1)), isNull);
  });

  test('пустой список — null', () {
    expect(pickHost(const [], 'a', Random()), isNull);
  });
}
