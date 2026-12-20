import 'package:adapty_flutter/adapty_flutter.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/experimental/mutation.dart';

import '../data/api/api_errors.dart';
import 'format.dart';

/// Человекочитаемый текст ошибки для UI.
String errorText(Object error) => switch (error) {
  TrialCooldown(:final endsAt?) => 'Пробный период снова будет доступен ${formatDate(endsAt)}',
  TrialCooldown() => 'Пробный период пока недоступен',
  UserBanned() => 'Аккаунт заблокирован',
  UserNotFound() => 'Подписка не найдена',
  DioException() => 'Нет связи с сервером',
  AdaptyError(:final message) => message,
  _ => 'Что-то пошло не так',
};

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
