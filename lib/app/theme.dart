import 'package:material_ui/material_ui.dart';

/// Тёмная строгая тема на стандартном Material 3.
final appTheme = ThemeData(
  colorScheme: ColorScheme.fromSeed(
    seedColor: const Color(0xFF00E676),
    brightness: .dark,
    surface: const Color(0xFF0B0D0C),
  ),
  scaffoldBackgroundColor: const Color(0xFF0B0D0C),
  appBarTheme: const AppBarTheme(centerTitle: true, scrolledUnderElevation: 0),
);

/// Позитивный SnackBar в светло-зелёной гамме терминальной темы.
SnackBar positiveSnackBar(BuildContext context, String text, {Key? key}) {
  final scheme = Theme.of(context).colorScheme;
  return SnackBar(
    key: key,
    backgroundColor: scheme.primary,
    content: Text(text, style: TextStyle(color: scheme.onPrimary)),
  );
}

/// Моноширинный вариант стиля для «терминальных» надписей.
TextStyle? mono(TextStyle? style) =>
    style?.copyWith(fontFamily: 'monospace', fontFamilyFallback: const ['Menlo', 'Courier'], letterSpacing: 1.2);
