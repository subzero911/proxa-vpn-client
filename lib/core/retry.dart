/// Не повторяем сетевые ошибки автоматически: повтор только по действию пользователя.
Duration? noRetry(int retryCount, Object error) => null;
