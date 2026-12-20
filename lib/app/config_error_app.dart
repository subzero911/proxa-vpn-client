import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// Показывается вместо приложения, если запуск выполнен без рабочего env.json.
class ConfigErrorApp extends StatelessWidget {
  const ConfigErrorApp({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: appTheme,
    home: Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const .all(32),
            child: Column(
              mainAxisSize: .min,
              spacing: 20,
              children: [
                Icon(Icons.settings_ethernet, size: 56, color: appTheme.colorScheme.error),
                Text('Ошибка конфигурации', style: Theme.of(context).textTheme.headlineSmall),
                Text(message, textAlign: .center),
                const SelectableText(
                  'flutter run --dart-define-from-file=env.json',
                  textAlign: .center,
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
