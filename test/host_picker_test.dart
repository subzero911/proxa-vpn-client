import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:proxa_vpn_mobile/domain/host_picker.dart';
import 'package:proxa_vpn_mobile/domain/vpn_host.dart';

VpnHost _host(String id) =>
    VpnHost(id: id, remark: id, protocol: 'vless', address: '1.1.1.1', port: 443, config: '{}');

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

  test('пустой список — null', () {
    expect(pickHost(const [], 'a', Random()), isNull);
  });
}
