# Proxa VPN — заметки для агентов

## Стек
- Состояние/DI: Riverpod 3 + riverpod_generator (`@riverpod`), side-effects — через `Mutation` (`flutter_riverpod/experimental/mutation.dart`), запуск из UI — `runMutation` из `lib/core/errors.dart`.
- HTTP: dio + retrofit (`lib/data/api/proxa_api.dart`), `ApiClient` — фасад с маппингом ошибок в `ApiError`.
- VPN: flutter_vless; Material — пакет `material_ui`.
- Зависимости добавлять самых свежих версий с pub.dev (`flutter pub add <pkg>`).
- В тестах зависимости мокать через `mockito` (`@GenerateNiceMocks`); ручные `Fake` допустимы для тестовых объектов, которые нельзя смоделировать mockito.

## Команды
- Кодогенерация: `dart run build_runner build`
- Анализ: `flutter analyze` (включая riverpod_lint)
- Тесты: `flutter test`
- Сборка: `flutter build apk --debug --dart-define-from-file=env.example.json`, `flutter build ios --no-codesign --debug --dart-define-from-file=env.example.json`
- Проверка нативной настройки VPN: `dart run flutter_vless:doctor --platform android|ios --vpn`
- Конфиг: `env.json` (не в git) по образцу `env.example.json`; запуск — `flutter run --dart-define-from-file=env.json`.
- Приложение не запускать автоматически — пользователь проверяет сам.

## Публикация изменений
- По умолчанию завершай задачи с изменениями в репозитории открытием PR в основную ветку. Сделай коммит в отдельной ветке, отправь её на GitHub и приложи ссылку на PR в итоговом ответе.
- Если для задачи уже есть PR, обнови его. Если пользователь явно просит оставить изменения локально, сохрани их в рабочей копии.
