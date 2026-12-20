String _two(int value) => value.toString().padLeft(2, '0');

/// Длительность сессии в формате HH:MM:SS.
String formatDuration(int seconds) =>
    '${_two(seconds ~/ 3600)}:${_two(seconds % 3600 ~/ 60)}:${_two(seconds % 60)}';

/// Дата в локальном времени: dd.MM.yyyy HH:mm.
String formatDate(DateTime date) {
  final local = date.toLocal();
  return '${_two(local.day)}.${_two(local.month)}.${local.year} ${_two(local.hour)}:${_two(local.minute)}';
}
