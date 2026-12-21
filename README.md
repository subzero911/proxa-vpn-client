# Proxa VPN

Мобильный VPN-клиент (Android и iOS) для сервиса на базе PasarGuard. Приложение берёт подписку с нашего API-сервера (`pasarguard-api-server`), показывает список хостов и подключает VPN одной кнопкой. Подписка оплачивается через Platega — тем же механизмом, что и в Telegram-боте.

## Что умеет

- **Онбординг** — 4 экрана при первом запуске, затем больше не показывается (флаг в sembast).
- **Главный экран** — большая круглая кнопка ВКЛ/ВЫКЛ. Подключается к выбранному хосту, а если хост не выбран — к случайному.
- **Серверы** — список хостов из панели. Если VPN выключен, выбор сохраняется для следующего подключения. Если включён — приложение переподключается на выбранный хост. Пункт «Авто» возвращает случайный выбор.
- **Оплата** — тарифы приходят с сервера (`GET /payments/plans`, те же, что в боте), оплата на странице Platega в системном браузере, ожидание подтверждения и «Проверить оплату». Оплата разовая, без автопродления.
- **Триал** — если подписки нет, на главном экране предлагается пробный период: 3 суток (`APP_TRIAL_DURATION_MINUTES` на сервере), один раз и без кулдауна. После окончания доступна только покупка. Для повторного теста триал сбрасывается админским `DELETE /subscription/{user_id}/trial` на API-сервере.

Протоколы: VLESS (Reality, XHTTP), Hysteria2 и другие, которые поддерживает [`flutter_vless`](https://pub.dev/packages/flutter_vless) (ядро Xray).

## Как это работает

```
старт приложения
  └─ main.dart: открыть sembast, получить user_id
       └─ ProviderScope (хранилище и user_id передаются как overrides)

user_id = "{ios|android}-{id устройства}"  — идентификатор пользователя в API и в панели

subscriptionProvider
  ├─ GET /subscription/{user_id}/status   → активна ли подписка
  ├─ GET /subscription/{user_id}/links    → subscription_url панели
  ├─ скачать subscription_url (User-Agent ProxaVPN/1.0 → панель отдаёт base64-ссылки)
  └─ parseSubscription() → список VpnHost

vpnProvider
  └─ pickHost(выбранный или случайный) → flutter_vless.startVless(...)
```

Результат загрузки подписки — одно из состояний (`lib/domain/subscription_state.dart`):

| Состояние | Когда | Что видит пользователь |
|---|---|---|
| `NoUser` | сервер вернул 404 | предложение триала и оплаты |
| `Expired` | подписка истекла | триал (если ещё не использован) и оплата |
| `Banned` | аккаунт заблокирован | сообщение |
| `Active` | подписка или триал активны | хосты, кнопка ВКЛ |

**Покупка.** Механизм тот же, что у бота, но покупатель определяется по `user_id`, а не по Telegram ID:

```
Купить (тариф)
  ├─ POST /payments/ {user_id, plan_key}  → {confirmation_url, payment_id}
  ├─ открыть confirmation_url в системном браузере (url_launcher, externalApplication)
  ├─ экран «Ожидаем оплату…»: раз в 3 с GET /payments/{payment_id}/status?user_id=…
  │     pending → ждём;  canceled/refunded → «Платёж был отменён»;  ~20 мин без ответа → таймаут
  └─ succeeded → ждём, пока GET /subscription/{user_id}/status покажет продление (expires_at вырос),
                 затем обновляем подписку и закрываем экран
```

Platega сообщает «оплачено» раньше, чем её вебхук продлит подписку на нашем сервере, поэтому после `succeeded` приложение дожидается реального роста `expires_at` (до ~10 проверок), а не обновляет подписку вслепую. Если подписка не продлилась, показывается подсказка нажать «Проверить оплату» — эта кнопка просто обновляет подписку и пригодится, если оплата прошла уже после закрытия экрана ожидания. Ожидающий платёж хранится только в памяти: после перезапуска приложения подписка подтянется обычной загрузкой статуса.

## Структура проекта

```
lib/
  main.dart                 инициализация и ProviderScope
  app/                      MaterialApp, тема, роутер (go_router)
  core/                     конфиг, форматирование, тексты ошибок
  data/
    api/                    Retrofit-интерфейсы, ApiClient, модели ответов
    storage/app_storage.dart  sembast: онбординг, выбранный хост
    device_id.dart          получение user_id
  domain/                   чистая логика без Flutter-UI
    subscription_parser.dart  подписка → список хостов
    host_picker.dart        выбранный или случайный хост
    subscription_state.dart состояния подписки
    vpn_host.dart           модель хоста
  providers/                Riverpod-провайдеры
  features/                 экраны: onboarding, home, hosts, paywall
test/                       тесты на хрупкие места
```

### Управление состоянием

Используется Riverpod 3 с кодогенерацией (`@riverpod`):

- **Чтение** данных — обычные провайдеры (`subscriptionProvider`, `vpnProvider`, `paymentPlansProvider`, опрос `paymentStatusProvider`).
- **Действия** (включить VPN, начать триал, купить, проверить оплату) — `Mutation` из `flutter_riverpod/experimental/mutation.dart`. Через них кнопки показывают загрузку, а ошибки попадают в SnackBar. Из UI мутации запускаются через `runMutation` (`lib/core/errors.dart`).
- Хранилище и `user_id` готовятся асинхронно до `runApp` и передаются через `ProviderScope(overrides: ...)`, поэтому в UI не нужны состояния загрузки для них.

## Запуск

Нужен Flutter (см. `environment` в `pubspec.yaml`).

1. Создайте `env.json` по образцу `env.example.json` (файл в `.gitignore`):

   | Ключ | Что это |
   |---|---|
   | `API_BASE_URL` | адрес `pasarguard-api-server` |
   | `CLIENT_API_KEY` | ключ клиента (старт триала, создание платежа и проверка его статуса) |
   | `SHOW_TEST_PLAN` | `true` — показывать тестовый тариф `test_*` (1 ₽) на экране оплаты; в боевых сборках не указывать |

   Для оплаты на сервере должна быть настроена Platega. `PLATEGA_APP_RETURN_URL` / `PLATEGA_APP_FAILED_URL` необязательны: без них Platega никуда не перенаправляет, и пользователь сам возвращается в приложение (см. README `pasarguard-api-server`).

2. Запуск:

   ```bash
   flutter pub get
   dart run build_runner build
   flutter run --dart-define-from-file=env.json
   ```

   Для запуска через F5 в VS Code конфигурации `.vscode/launch.json` уже содержат этот аргумент. Если `env.json` отсутствует или `API_BASE_URL` заполнен неверно, приложение сразу покажет экран ошибки конфигурации вместо сетевых таймаутов.

   Если подписка не загружается, проверьте, что адрес API доступен именно с телефона и используется HTTPS. Кнопка «Повторить» на главном экране показывает ход запроса; сетевые ошибки автоматически не повторяются.

### Настройка iOS (один раз, вручную в Xcode)

Нативные части VPN (расширение `XrayTunnel`, App Group, entitlements) уже добавлены. Остаётся:

1. Выбрать Apple Team для таргетов `Runner` и `XrayTunnel`.
2. Зарегистрировать App Group `group.com.proxa.vpn` и включить Network Extension (Packet Tunnel) для обоих App ID.

VPN на iOS работает только на реальном устройстве. Bundle ID — `com.proxa.vpn`.

## Разработка

```bash
dart run build_runner build      # кодогенерация (Riverpod, json, Retrofit)
flutter analyze                  # анализ вместе с riverpod_lint
flutter test                     # тесты
dart run flutter_vless:doctor --platform android --vpn   # проверка нативной настройки VPN
dart run flutter_vless:doctor --platform ios --vpn
```

Сборки для проверки:

```bash
flutter build apk --debug --dart-define-from-file=env.example.json
flutter build ios --no-codesign --debug --dart-define-from-file=env.example.json
```

### Иконка приложения

Иконка (неоновый символ питания на тёмном фоне) лежит в `assets/icon/`. Чтобы обновить иконки платформ после замены PNG:

```bash
dart run flutter_launcher_icons
```

Настройки — в секции `flutter_launcher_icons` в `pubspec.yaml`. После правок пересоберите приложение.

### Релизный APK (показать другу)

```bash
flutter build apk --release --dart-define-from-file=env.json
```

Файл: `build/app/outputs/flutter-apk/app-release.apk`. Чтобы получить меньшие файлы под каждую архитектуру (обычно нужен `arm64-v8a`):

```bash
flutter build apk --release --split-per-abi --dart-define-from-file=env.json
```

Заметки:
- Релиз подписывается debug-ключом (см. `android/app/build.gradle.kts`): для установки вручную этого достаточно, для Google Play нужен свой keystore.
- `env.json` вшивается в APK целиком, включая `CLIENT_API_KEY`, поэтому публично такой файл раздавать не стоит.
- Перед отправкой проверьте релиз на своём телефоне: сжатие кода (R8) может сломать то, что работает в debug.
- Для iOS так не получится: нужна подпись и TestFlight либо ad-hoc с UDID устройства.

### Тесты

Тестов немного, они покрывают только то, что легко сломать:

- `subscription_parser_test` — разбор подписки (Reality, XHTTP, Hysteria2, битые строки);
- `subscription_provider_test` — состояния подписки при разных ответах API и разбор JSON `/status`;
- `host_picker_test` — выбор хоста;
- `config_errors_test` — проверка адреса API и тексты сетевых ошибок;
- `home_page_test` — центрирование главного экрана и повторный запрос без скрытых автоповторов Riverpod;
- `api_client_test` — HWID-заголовки, триал, запросы оплаты (тело, `user_id` в query, разбор тарифов и статусов, `PaymentCreationFailed`);
- `payment_plans_test` — скрытие тестового тарифа и сортировка;
- `paywall_provider_test` — покупка, опрос статуса (сбои сети, отмена, таймаут), ожидание продления подписки;
- `paywall_page_test` — экран оплаты целиком: тарифы, ожидание, успех, отмена, сообщения об ошибках. Общие фейки лежат в `test/support/`.

## Известные ограничения

- `CLIENT_API_KEY` находится в приложении и может быть извлечён. Для защиты от злоупотребления триалами стоит добавить App Attest / Play Integrity или ограничение по IP на сервере.
- `identifierForVendor` на iOS меняется, если удалить все приложения вендора: пользователь получит новый `user_id`. Подписка привязана к `user_id`, а «восстановления покупок» (как было в Adapty) нет, поэтому после такой смены оплаченная подписка пропадёт из приложения.
- Оплата разовая: автопродления нет, по окончании срока нужно оплатить снова.
- Оплата на внешней странице: для публикации в App Store / Google Play продажа цифровой подписки в обход встроенных покупок может не пройти проверку (для TestFlight, ручной установки и APK это неважно).
- При скачивании подписки приложение отправляет HWID-заголовки (`X-HWID`, `X-Device-OS`, `X-Ver-OS`, `X-Device-Model`), как требует панель. Лимит устройств задаётся в панели: ставьте не меньше 2, иначе после переустановки на iOS (меняется `identifierForVendor`) пользователь упрётся в `Device limit reached`.
- Формат подписки зависит от правил панели PasarGuard (по User-Agent). Приложение рассчитывает на формат `links_base64`.
- Мутации Riverpod — экспериментальный API.
