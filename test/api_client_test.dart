import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxa_vpn_mobile/data/api/api_client.dart';
import 'package:proxa_vpn_mobile/data/api/api_errors.dart';
import 'package:proxa_vpn_mobile/data/api/models/payment_models.dart';
import 'package:proxa_vpn_mobile/data/device_id.dart';

const _device = DeviceIdentity(
  platform: 'ios',
  id: 'ABC-123',
  os: 'iOS',
  osVersion: '18.1',
  model: 'iPhone15,2',
);

/// Заголовки JSON-ответа: Dio разбирает тело в Map только при таком Content-Type.
const _jsonHeaders = {
  Headers.contentTypeHeader: [Headers.jsonContentType],
};

/// Адаптер, запоминающий запрос и отдающий заданный ответ.
class _CapturingAdapter implements HttpClientAdapter {
  _CapturingAdapter(this.status, this.body, {this.headers});

  final int status;
  final String body;
  final Map<String, List<String>>? headers;
  RequestOptions? captured;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    captured = options;
    return ResponseBody.fromString(body, status, headers: headers);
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

  group('оплата', () {
    test('тарифы сервера разбираются вместе с ключами', () async {
      final adapter = _CapturingAdapter(
        200,
        '{"30d":{"label":"1 месяц","days":30,"price":399},"7d":{"label":"1 неделя","days":7,"price":149}}',
        headers: _jsonHeaders,
      );

      final plans = await _client(adapter).plans();

      expect(adapter.captured!.uri.path, '/payments/plans');
      expect(plans.map((p) => p.key), ['30d', '7d']);
      expect(plans.first.label, '1 месяц');
      expect(plans.first.days, 30);
      expect(plans.first.price, 399);
    });

    test('создание платежа отправляет user_id и plan_key с ключом клиента', () async {
      final adapter = _CapturingAdapter(
        200,
        '{"confirmation_url":"https://pay.example/x","payment_id":"tx-1"}',
        headers: _jsonHeaders,
      );

      final payment = await _client(adapter).createPayment('ios-ABC', '30d');

      expect(adapter.captured!.method, 'POST');
      expect(adapter.captured!.uri.path, '/payments/');
      expect(adapter.captured!.data, {'user_id': 'ios-ABC', 'plan_key': '30d'});
      expect(adapter.captured!.headers['Authorization'], startsWith('Bearer'));
      expect(payment.confirmationUrl, 'https://pay.example/x');
      expect(payment.paymentId, 'tx-1');
    });

    test('ошибка сервера при создании платежа → PaymentCreationFailed', () async {
      final adapter = _CapturingAdapter(500, '{"detail":"Payment creation failed"}');

      expect(
        _client(adapter).createPayment('ios-ABC', '30d'),
        throwsA(isA<PaymentCreationFailed>()),
      );
    });

    test('статус платежа запрашивается с user_id в query', () async {
      final adapter = _CapturingAdapter(
        200,
        '{"payment_id":"tx-1","status":"succeeded"}',
        headers: _jsonHeaders,
      );

      final status = await _client(adapter).paymentStatus('ios-ABC', 'tx-1');

      expect(adapter.captured!.uri.path, '/payments/tx-1/status');
      expect(adapter.captured!.uri.queryParameters, {'user_id': 'ios-ABC'});
      expect(adapter.captured!.headers['Authorization'], startsWith('Bearer'));
      expect(status, PaymentStatus.succeeded);
    });

    test('неизвестный статус платежа считается незавершённым', () async {
      final adapter = _CapturingAdapter(
        200,
        '{"payment_id":"tx-1","status":"something_new"}',
        headers: _jsonHeaders,
      );

      expect(await _client(adapter).paymentStatus('ios-ABC', 'tx-1'), PaymentStatus.pending);
    });

    test('404 статуса платежа не превращается в «пользователя нет»', () async {
      final adapter = _CapturingAdapter(404, '{"detail":"Payment not found"}');

      expect(
        _client(adapter).paymentStatus('ios-ABC', 'tx-1'),
        throwsA(isA<DioException>()),
      );
    });
  });
}
