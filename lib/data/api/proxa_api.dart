import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';

import 'models/payment_models.dart';
import 'models/subscription_models.dart';

part 'proxa_api.g.dart';

/// Retrofit-интерфейс pasarguard-api-server.
@RestApi()
abstract class ProxaApi {
  factory ProxaApi(Dio dio, {String? baseUrl}) = _ProxaApi;

  @GET('/subscription/{userId}/status')
  Future<SubscriptionStatus> status(@Path() String userId);

  @GET('/subscription/{userId}/links')
  Future<SubscriptionLink> links(@Path() String userId);

  @POST('/subscription/{userId}/trial')
  Future<void> startTrial(
    @Path() String userId,
    @Header('Authorization') String authorization,
    @Body() Map<String, String> body,
  );

  /// Публичный эндпоинт: словарь `{ключ тарифа: {label, days, price}}` (`dynamic` — генератор не умеет `Map<String, dynamic>`).
  @GET('/payments/plans')
  Future<dynamic> plans();

  @POST('/payments/')
  Future<PaymentCreated> createPayment(
    @Header('Authorization') String authorization,
    @Body() Map<String, String> body,
  );

  @GET('/payments/{paymentId}/status')
  Future<PaymentStatusResponse> paymentStatus(
    @Path() String paymentId,
    @Query('user_id') String userId,
    @Header('Authorization') String authorization,
  );
}

/// Retrofit-интерфейс подписки панели; baseUrl — полный subscription_url.
@RestApi()
abstract class PanelSubscriptionApi {
  factory PanelSubscriptionApi(Dio dio, {String? baseUrl}) = _PanelSubscriptionApi;

  @GET('')
  Future<String> download(
    @Header('User-Agent') String userAgent,
    @Header('X-HWID') String hwid,
    @Header('X-Device-OS') String deviceOs,
    @Header('X-Ver-OS') String osVersion,
    @Header('X-Device-Model') String deviceModel,
  );
}
