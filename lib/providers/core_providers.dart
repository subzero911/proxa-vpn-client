import 'package:dio/dio.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../core/config.dart';
import '../data/api/api_client.dart';
import '../data/storage/app_storage.dart';

part 'core_providers.g.dart';

/// Открывается в main и передаётся через override.
@Riverpod(keepAlive: true)
AppStorage appStorage(Ref ref) => throw UnimplementedError('appStorage переопределяется в main');

/// `{platform}-{device_id}`; вычисляется в main и передаётся через override.
@Riverpod(keepAlive: true)
String userId(Ref ref) => throw UnimplementedError('userId переопределяется в main');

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
ApiClient apiClient(Ref ref) => ApiClient(ref.watch(dioProvider));
