import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../core/config.dart';
import 'api_errors.dart';
import 'models/subscription_models.dart';
import 'proxa_api.dart';

/// Фасад над Retrofit-сервисами: переводит HTTP-ошибки в [ApiError].
class ApiClient {
  ApiClient(this._dio) : _api = ProxaApi(_dio);

  final Dio _dio;
  final ProxaApi _api;

  Future<SubscriptionStatus> status(String userId) => _guard('status', () => _api.status(userId));

  Future<String?> subscriptionUrl(String userId) =>
      _guard('links', () async => (await _api.links(userId)).subscriptionUrl);

  Future<void> startTrial(String userId) =>
      _guard('trial', () => _api.startTrial(userId, 'Bearer ${AppConfig.clientApiKey}'));

  /// Скачивает содержимое подписки из панели.
  Future<String> downloadSubscription(String url) =>
      PanelSubscriptionApi(_dio, baseUrl: url).download(AppConfig.subscriptionUserAgent);

  /// Логирует эндпоинт и `detail` сервера; URL и токены в лог не попадают.
  Future<T> _guard<T>(String endpoint, Future<T> Function() request) async {
    try {
      return await request();
    } on DioException catch (e) {
      final response = e.response;
      final detail = response?.data is Map ? (response!.data as Map)['detail'] : null;
      debugPrint('API $endpoint: HTTP ${response?.statusCode ?? e.type.name}, detail: $detail');
      final error = detail is Map ? detail['error'] : null;
      throw switch ((response?.statusCode, error)) {
        (404, _) => const UserNotFound(),
        (403, 'user_banned') => const UserBanned(),
        (403, 'trial_cooldown') => TrialCooldown(DateTime.tryParse('${detail['cooldown_ends_at']}')),
        _ => e,
      };
    }
  }
}
