import 'dart:io';
import 'dart:math';

import 'package:android_id/android_id.dart';
import 'package:device_info_plus/device_info_plus.dart';

import 'storage/app_storage.dart';

/// Идентификация устройства: user_id для API и данные для HWID-заголовков панели.
class DeviceIdentity {
  const DeviceIdentity({
    required this.platform,
    required this.id,
    required this.os,
    required this.osVersion,
    required this.model,
  });

  /// `ios` или `android` — префикс user_id.
  final String platform;

  /// Стабильный идентификатор устройства; он же X-HWID.
  final String id;
  final String os;
  final String osVersion;
  final String model;

  /// user_id в формате `{platform}-{device_id}`.
  String get userId => '$platform-$id';
}

Future<DeviceIdentity> resolveDevice(AppStorage storage) async {
  final plugin = DeviceInfoPlugin();
  if (Platform.isIOS) {
    final info = await plugin.iosInfo;
    return DeviceIdentity(
      platform: 'ios',
      id: info.identifierForVendor ?? await _fallbackId(storage),
      os: 'iOS',
      osVersion: info.systemVersion,
      model: info.utsname.machine,
    );
  }
  final info = await plugin.androidInfo;
  return DeviceIdentity(
    platform: 'android',
    id: await const AndroidId().getId() ?? await _fallbackId(storage),
    os: 'Android',
    osVersion: info.version.release,
    model: '${info.manufacturer} ${info.model}',
  );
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
