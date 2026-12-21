import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/experimental/mutation.dart';

import '../data/api/api_errors.dart';
import 'format.dart';

/// Человекочитаемый текст ошибки для UI.
String errorText(Object error) => switch (error) {
  TrialAlreadyUsed() => 'Пробный период уже использован. Оформите подписку',
  TrialCooldown(:final endsAt?) => 'Пробный период снова будет доступен ${formatDate(endsAt)}',
  TrialCooldown() => 'Пробный период пока недоступен',
  DeviceLimitReached() => 'Достигнут лимит устройств для этой подписки',
  UserBanned() => 'Аккаунт заблокирован',
  UserNotFound() => 'Подписка не найдена',
  SubscriptionInactive() => 'Подписка неактивна. Оформите подписку',
  PaymentCreationFailed() => 'Не удалось создать платёж. Попробуйте позже',
  PaymentPageUnavailable() => 'Не удалось открыть страницу оплаты',
  PaymentCanceled() => 'Платёж был отменён',
  PaymentTimeout() => 'Время ожидания оплаты истекло. Если вы оплатили, нажмите «Проверить оплату»',
  PaymentNotActivated() => 'Оплата получена, подписка скоро активируется. Нажмите «Проверить оплату»',
  DioException() => _dioErrorText(error),
  _ => 'Что-то пошло не так',
};

String _dioErrorText(DioException error) {
  if (error.error is HandshakeException) return 'Не удалось установить защищённое HTTPS-соединение';
  if (error.error is SocketException) return 'Сервер недоступен. Проверьте интернет и адрес API';
  return switch (error.type) {
    DioExceptionType.connectionTimeout ||
    DioExceptionType.sendTimeout ||
    DioExceptionType.receiveTimeout ||
    DioExceptionType.transformTimeout => 'Сервер не отвечает: превышено время ожидания',
    DioExceptionType.badCertificate => 'Сервер использует недоверенный сертификат',
    DioExceptionType.connectionError => 'Сервер недоступен. Проверьте интернет и адрес API',
    DioExceptionType.badResponse => 'Ошибка сервера: HTTP ${error.response?.statusCode ?? 'неизвестно'}',
    DioExceptionType.cancel => 'Запрос отменён',
    DioExceptionType.unknown => 'Ошибка сети. Проверьте адрес API и интернет',
  };
}

/// Запускает мутацию из UI. Ошибка не теряется: она остаётся в состоянии мутации и показывается через ref.listen.
Future<T?> runMutation<T>(
  Mutation<T> mutation,
  MutationTarget target,
  Future<T> Function(MutationTransaction tsx) cb,
) async {
  try {
    return await mutation.run(target, cb);
  } on Object {
    return null;
  }
}
