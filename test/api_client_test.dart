import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxa_vpn_mobile/data/api/api_client.dart';
import 'package:proxa_vpn_mobile/data/api/api_errors.dart';
import 'package:proxa_vpn_mobile/data/device_id.dart';

const _device = DeviceIdentity(
  platform: 'ios',
  id: 'ABC-123',
  os: 'iOS',
  osVersion: '18.1',
  model: 'iPhone15,2',
);

/// Адаптер, запоминающий запрос и отдающий заданный ответ.
class _CapturingAdapter implements HttpClientAdapter {
  _CapturingAdapter(this.status, this.body);

  final int status;
  final String body;
  RequestOptions? captured;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    captured = options;
    return ResponseBody.fromString(body, status);
  }

  @override
  void close({bool force = false}) {}
}

ApiClient _client(_CapturingAdapter adapter) =>
    ApiClient(Dio(BaseOptions(baseUrl: 'https://api.example.com'))..httpClientAdapter = adapter, _device);

void main() {
  test('загрузка подписки отправляет HWID-заголовки устройства', () async {
    final adapter = _CapturingAdapter(200, 'vless://x');

    await _client(adapter).downloadSubscription('https://panel.example.com/sub/token');

    final headers = adapter.captured!.headers;
    expect(headers['X-HWID'], 'ABC-123');
    expect(headers['X-Device-OS'], 'iOS');
    expect(headers['X-Ver-OS'], '18.1');
    expect(headers['X-Device-Model'], 'iPhone15,2');
    expect(headers['User-Agent'], isNotEmpty);
    expect(adapter.captured!.uri.host, 'panel.example.com');
  });

  test('403 «Device limit reached» от панели → DeviceLimitReached', () async {
    final adapter = _CapturingAdapter(403, '{"detail":"Device limit reached"}');

    expect(
      _client(adapter).downloadSubscription('https://panel.example.com/sub/token'),
      throwsA(isA<DeviceLimitReached>()),
    );
  });

  test('404 панели не превращается в «пользователя нет»', () async {
    final adapter = _CapturingAdapter(404, '{"detail":"Not Found"}');

    expect(
      _client(adapter).downloadSubscription('https://panel.example.com/sub/token'),
      throwsA(isA<DioException>()),
    );
  });

  test('запрос триала отправляет source=app', () async {
    final adapter = _CapturingAdapter(200, '{}');

    await _client(adapter).startTrial('ios-ABC');

    expect(adapter.captured!.data, {'source': 'app'});
  });

  test('403 trial_already_used → TrialAlreadyUsed', () async {
    final adapter = _CapturingAdapter(403, '{"detail":{"error":"trial_already_used"}}');

    expect(
      _client(adapter).startTrial('ios-ABC'),
      throwsA(isA<TrialAlreadyUsed>()),
    );
  });
}
