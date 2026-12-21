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

/// Панель отказала: исчерпан лимит устройств подписки (403 Device limit reached).
class DeviceLimitReached extends ApiError {
  const DeviceLimitReached();
}

/// Триал недоступен до [endsAt] (403 trial_cooldown).
class TrialCooldown extends ApiError {
  const TrialCooldown(this.endsAt);

  final DateTime? endsAt;
}

/// Одноразовый триал приложения уже использован (403 trial_already_used).
class TrialAlreadyUsed extends ApiError {
  const TrialAlreadyUsed();
}
