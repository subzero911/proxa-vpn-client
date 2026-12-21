import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'app/config_error_app.dart';
import 'core/config.dart';
import 'data/analytics.dart';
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
  final analytics = await createAnalytics(device);

  runApp(
    ProviderScope(
      overrides: [
        appStorageProvider.overrideWithValue(storage),
        userIdProvider.overrideWithValue(device.userId),
        deviceIdentityProvider.overrideWithValue(device),
        analyticsProvider.overrideWithValue(analytics),
      ],
      child: const ProxaApp(),
    ),
  );
}
