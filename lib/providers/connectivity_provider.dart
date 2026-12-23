import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';

final connectivityProvider = StreamProvider.autoDispose<InternetStatus>((ref) {
  final connection = InternetConnection.createInstance();
  ref.onDispose(connection.dispose);
  return connection.onStatusChange;
});
