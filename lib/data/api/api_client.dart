import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../core/config.dart';
import '../device_id.dart';
import 'api_errors.dart';
import 'models/payment_models.dart';
import 'models/subscription_models.dart';
import 'proxa_api.dart';

/// Фасад над Retrofit-сервисами: переводит HTTP-ошибки в [ApiError].
class ApiClient {
  ApiClient(this._dio, this._device) : _api = ProxaApi(_dio);

  final Dio _dio;
  final DeviceIdentity _device;
  final ProxaApi _api;

  Future<SubscriptionStatus> status(String userId) => _guard('status', () => _api.status(userId));

  Future<String?> subscriptionUrl(String userId) =>
      _guard('links', () async => (await _api.links(userId)).subscriptionUrl);

  Future<void> startTrial(String userId) =>
      _guard('trial', () => _api.startTrial(userId, _authorization, {'source': 'app'}));

  /// Тарифы сервера, как их видит бот (`GET /payments/plans`).
  Future<List<PaymentPlan>> plans() => _guard('plans', () async {
    final data = await _api.plans() as Map<String, dynamic>;
    return [
      for (final MapEntry(:key, :value) in data.entries)
        PaymentPlan.fromJson({...(value as Map<String, dynamic>), 'key': key}),
    ];
  }, mapUserErrors: false);

  /// Создаёт платёж за тариф [planKey]; сбой сервера превращается в [PaymentCreationFailed].
  Future<PaymentCreated> createPayment(String userId, String planKey) async {
    try {
      return await _guard(
        'payment',
        () => _api.createPayment(_authorization, {'user_id': userId, 'plan_key': planKey}),
        mapUserErrors: false,
      );
    } on DioException catch (e) {
      if (e.type == DioExceptionType.badResponse) throw const PaymentCreationFailed();
      rethrow;
    }
  }

  Future<PaymentStatus> paymentStatus(String userId, String paymentId) => _guard(
    'payment status',
    () async => (await _api.paymentStatus(paymentId, userId, _authorization)).status,
    mapUserErrors: false,
  );

  String get _authorization => 'Bearer ${AppConfig.clientApiKey}';

  /// Скачивает содержимое подписки из панели, передавая HWID устройства.
  Future<String> downloadSubscription(String url) => _guard(
    'subscription',
    () => PanelSubscriptionApi(_dio, baseUrl: url).download(
      AppConfig.subscriptionUserAgent,
      _headerValue(_device.id),
      _headerValue(_device.os),
      _headerValue(_device.osVersion),
      _headerValue(_device.model),
    ),
    mapUserErrors: false,
  );

  /// В заголовках допустимы только печатные ASCII-символы.
  String _headerValue(String value) => value.replaceAll(RegExp(r'[^\x20-\x7E]'), '').trim();

  /// Логирует эндпоинт и `detail` сервера; URL и токены в лог не попадают.
  /// [mapUserErrors] выключен для панели: её 404 не означает «пользователя нет».
  Future<T> _guard<T>(String endpoint, Future<T> Function() request, {bool mapUserErrors = true}) async {
    try {
      return await request();
    } on DioException catch (e) {
      final response = e.response;
      final detail = _detailOf(response?.data);
      debugPrint('API $endpoint: HTTP ${response?.statusCode ?? e.type.name}, detail: $detail');
      final error = detail is Map ? detail['error'] : null;
      throw switch ((response?.statusCode, error)) {
        (403, _) when '$detail'.contains('Device limit') => const DeviceLimitReached(),
        (404, _) when mapUserErrors => const UserNotFound(),
        (403, 'user_banned') when mapUserErrors => const UserBanned(),
        (403, 'trial_cooldown') when mapUserErrors => TrialCooldown(
          DateTime.tryParse('${(detail as Map)['cooldown_ends_at']}'),
        ),
        (403, 'trial_already_used') when mapUserErrors => const TrialAlreadyUsed(),
        _ => e,
      };
    }
  }

  /// `detail` из тела ответа; тело может прийти строкой, если запрошен plain-ответ.
  Object? _detailOf(Object? data) {
    final body = switch (data) {
      String() => _tryJson(data),
      _ => data,
    };
    return body is Map ? body['detail'] : null;
  }

  Object? _tryJson(String text) {
    try {
      return jsonDecode(text);
    } on FormatException {
      return null;
    }
  }
}
