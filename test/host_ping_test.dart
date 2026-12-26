import 'package:flutter_riverpod/experimental/mutation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxa_vpn_mobile/providers/vpn_provider.dart';

void main() {
  test('пинг сохраняется после закрытия списка и обновляется при повторной проверке', () async {
    final container = ProviderContainer.test();
    final ping = hostPingProvider('a');
    final listener = container.listen(ping, (_, _) {});
    await pingHostMutation('a').run(container, (_) async => 42);
    await container.pump();
    listener.close();
    await container.pump();

    final reopened = container.listen(ping, (_, _) {});
    expect(reopened.read(), isA<MutationSuccess<int>>().having((s) => s.value, 'ping', 42));
    expect(container.read(hostPingProvider('b')), isA<MutationIdle<int>>());
    final refresh = pingHostMutation('a').run(container, (_) async => 17);
    reopened.close();
    await refresh;
    await container.pump();
    expect(container.read(ping), isA<MutationSuccess<int>>().having((s) => s.value, 'ping', 17));
  });
}
