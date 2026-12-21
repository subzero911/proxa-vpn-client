/// Проверяет адрес API и возвращает текст ошибки для экрана настройки.
String? apiBaseUrlError(String value) {
  final input = value.trim();
  if (input.isEmpty) {
    return 'Не задан API_BASE_URL. Создайте env.json по образцу env.example.json.';
  }
  final uri = Uri.tryParse(input);
  if (uri == null || !uri.isAbsolute || uri.host.isEmpty) {
    return 'API_BASE_URL должен быть полным адресом сервера, например https://api.example.com.';
  }
  if (uri.scheme != 'https' && uri.scheme != 'http') {
    return 'API_BASE_URL должен начинаться с https:// или http://.';
  }
  return null;
}

/// Конфигурация приложения из --dart-define-from-file=env.json.
abstract final class AppConfig {
  static const apiBaseUrl = String.fromEnvironment('API_BASE_URL');
  static const clientApiKey = String.fromEnvironment('CLIENT_API_KEY');
  static const posthogApiKey = String.fromEnvironment('POSTHOG_API_KEY');
  static const posthogHost = String.fromEnvironment('POSTHOG_HOST', defaultValue: 'https://eu.i.posthog.com');

  /// Показывать тестовый тариф (`test_*`) на экране оплаты; в бою выключено, как в боте.
  static const showTestPlan = bool.fromEnvironment('SHOW_TEST_PLAN');

  /// Базовый bundle ID; суффикс Packet Tunnel плагин добавляет сам.
  static const appBundleId = 'com.proxa.vpn';
  static const appGroup = 'group.com.proxa.vpn';

  /// User-Agent для загрузки подписки: попадает в правило панели `^.*` → links_base64.
  static const subscriptionUserAgent = 'ProxaVPN/1.0';
}
