import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

/// Разрешение на уведомления: на Android 13+ без него уведомление VPN-сервиса не видно в трее.
class NotificationPermission {
  const NotificationPermission();

  /// Нужно ли показывать системный запрос (только Android, пока разрешение не выдано).
  Future<bool> get needsRequest async =>
      defaultTargetPlatform == TargetPlatform.android && !await Permission.notification.isGranted;

  Future<void> request() => Permission.notification.request();
}
