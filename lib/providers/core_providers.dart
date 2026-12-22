import 'package:dio/dio.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../core/config.dart';
import '../data/analytics.dart';
import '../data/api/api_client.dart';
import '../data/device_id.dart';
import '../data/notification_permission.dart';
import '../data/storage/app_storage.dart';

part 'core_providers.g.dart';

/// Открывается в main и передаётся через override.
@Riverpod(keepAlive: true)
AppStorage appStorage(Ref ref) => throw UnimplementedError('appStorage переопределяется в main');

/// `{platform}-{device_id}`; вычисляется в main и передаётся через override.
@Riverpod(keepAlive: true)
String userId(Ref ref) => throw UnimplementedError('userId переопределяется в main');

/// Данные устройства (HWID); вычисляются в main и передаются через override.
@Riverpod(keepAlive: true)
DeviceIdentity deviceIdentity(Ref ref) => throw UnimplementedError('deviceIdentity переопределяется в main');

/// Аналитика приложения; в main заменяется на Amplitude при заданном ключе.
@Riverpod(keepAlive: true)
Analytics analytics(Ref ref) => const NoopAnalytics();

@Riverpod(keepAlive: true)
NotificationPermission notificationPermission(Ref ref) => const NotificationPermission();

@Riverpod(keepAlive: true)
Dio dio(Ref ref) {
  final dio = Dio(
    BaseOptions(
      baseUrl: AppConfig.apiBaseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
    ),
  );
  ref.onDispose(dio.close);
  return dio;
}

@Riverpod(keepAlive: true)
ApiClient apiClient(Ref ref) => ApiClient(ref.watch(dioProvider), ref.watch(deviceIdentityProvider));
