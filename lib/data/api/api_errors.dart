/// Ошибки API, на которые реагирует бизнес-логика.
sealed class ApiError implements Exception {
  const ApiError();
}

/// Пользователя нет в панели или подписка недоступна (404).
class UserNotFound extends ApiError {
  const UserNotFound();
}

/// Пользователь заблокирован (403 user_banned).
class UserBanned extends ApiError {
  const UserBanned();
}

/// Триал недоступен до [endsAt] (403 trial_cooldown).
class TrialCooldown extends ApiError {
  const TrialCooldown(this.endsAt);

  final DateTime? endsAt;
}
