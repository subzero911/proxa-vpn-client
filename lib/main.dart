import 'package:adapty_flutter/adapty_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'app/config_error_app.dart';
import 'core/config.dart';
import 'data/device_id.dart';
import 'data/storage/app_storage.dart';
import 'providers/core_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final configError = apiBaseUrlError(AppConfig.apiBaseUrl);
  if (configError != null) {
    runApp(ProviderScope(child: ConfigErrorApp(message: configError)));
    return;
  }

  final storage = await AppStorage.open();
  final device = await resolveDevice(storage);
  final userId = device.userId;

  // Без ключа (dev-сборка) Adapty не активируем — экран оплаты покажет ошибку.
  if (AppConfig.adaptyPublicKey.isNotEmpty) {
    await Adapty().activate(
      configuration: AdaptyConfiguration(apiKey: AppConfig.adaptyPublicKey)..withCustomerUserId(userId),
    );
  }

  runApp(
    ProviderScope(
      overrides: [
        appStorageProvider.overrideWithValue(storage),
        userIdProvider.overrideWithValue(userId),
        deviceIdentityProvider.overrideWithValue(device),
      ],
      child: const ProxaApp(),
    ),
  );
}
