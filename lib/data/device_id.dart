import 'dart:io';
import 'dart:math';

import 'package:android_id/android_id.dart';
import 'package:device_info_plus/device_info_plus.dart';

import 'storage/app_storage.dart';

/// Возвращает user_id в формате `{platform}-{device_id}`.
Future<String> resolveUserId(AppStorage storage) async {
  final platform = Platform.isIOS ? 'ios' : 'android';
  final deviceId = Platform.isIOS
      ? (await DeviceInfoPlugin().iosInfo).identifierForVendor
      : await const AndroidId().getId();
  return '$platform-${deviceId ?? await _fallbackId(storage)}';
}

/// Случайный ID на случай, если платформа не отдала идентификатор.
Future<String> _fallbackId(AppStorage storage) async {
  final saved = storage.fallbackDeviceId;
  if (saved != null) return saved;
  final random = Random.secure();
  final id = List.generate(16, (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
  await storage.setFallbackDeviceId(id);
  return id;
}
