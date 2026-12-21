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

/// Подписка неактивна (истекла или возвращена) при попытке подключения VPN.
class SubscriptionInactive extends ApiError {
  const SubscriptionInactive();
}

/// Сервер не смог создать платёж (ответ с ошибкой на `POST /payments/`).
class PaymentCreationFailed extends ApiError {
  const PaymentCreationFailed();
}

/// Не удалось открыть страницу оплаты в браузере.
class PaymentPageUnavailable extends ApiError {
  const PaymentPageUnavailable();
}

/// Платёж отменён, отклонён банком, возвращён или истёк.
class PaymentCanceled extends ApiError {
  const PaymentCanceled();
}

/// Время ожидания оплаты вышло.
class PaymentTimeout extends ApiError {
  const PaymentTimeout();
}

/// Платёж принят, но подписка на сервере ещё не продлена.
class PaymentNotActivated extends ApiError {
  const PaymentNotActivated();
}
