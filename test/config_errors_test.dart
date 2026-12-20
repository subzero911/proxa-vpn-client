import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxa_vpn_mobile/core/config.dart';
import 'package:proxa_vpn_mobile/core/errors.dart';

void main() {
  group('apiBaseUrlError', () {
    test('пустой адрес — ошибка настройки', () {
      expect(apiBaseUrlError(''), contains('API_BASE_URL'));
      expect(apiBaseUrlError('   '), contains('env.json'));
    });

    test('относительный и не-HTTP адрес отклоняются', () {
      expect(apiBaseUrlError('api.example.com'), isNotNull);
      expect(apiBaseUrlError('ftp://api.example.com'), contains('https://'));
    });

    test('полный HTTPS-адрес принимается', () {
      expect(apiBaseUrlError('https://api.example.com'), isNull);
      expect(apiBaseUrlError('https://api.example.com:8443/base'), isNull);
    });
  });

  group('errorText', () {
    test('таймаут не скрывается за общей ошибкой', () {
      final error = DioException(
        requestOptions: RequestOptions(),
        type: DioExceptionType.connectionTimeout,
      );

      expect(errorText(error), contains('время ожидания'));
    });

    test('HTTP 500 показывает код ответа', () {
      final request = RequestOptions();
      final error = DioException(
        requestOptions: request,
        response: Response(requestOptions: request, statusCode: 500),
        type: DioExceptionType.badResponse,
      );

      expect(errorText(error), contains('500'));
    });
  });
}
