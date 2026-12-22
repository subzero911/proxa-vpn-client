import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sembast/sembast_io.dart';

/// Локальное хранилище настроек на sembast; значения читаются один раз при старте.
class AppStorage {
  AppStorage._(
    this._db, {
    required this.onboardingDone,
    required this.selectedHostId,
    required this.fallbackDeviceId,
    required this.vpnPrimerShown,
    required this.notificationPrimerShown,
  });

  static const _onboardingKey = 'onboarding_done';
  static const _selectedHostKey = 'selected_host_id';
  static const _deviceIdKey = 'fallback_device_id';
  static const _vpnPrimerKey = 'vpn_primer_shown';
  static const _notificationPrimerKey = 'notification_primer_shown';
  static final _store = StoreRef<String, Object?>.main();

  final Database _db;
  bool onboardingDone;
  String? selectedHostId;
  String? fallbackDeviceId;
  bool vpnPrimerShown;
  bool notificationPrimerShown;

  static Future<AppStorage> open() async {
    final dir = await getApplicationSupportDirectory();
    final db = await databaseFactoryIo.openDatabase(p.join(dir.path, 'app.db'));
    return AppStorage._(
      db,
      onboardingDone: await _store.record(_onboardingKey).get(db) as bool? ?? false,
      selectedHostId: await _store.record(_selectedHostKey).get(db) as String?,
      fallbackDeviceId: await _store.record(_deviceIdKey).get(db) as String?,
      vpnPrimerShown: await _store.record(_vpnPrimerKey).get(db) as bool? ?? false,
      notificationPrimerShown: await _store.record(_notificationPrimerKey).get(db) as bool? ?? false,
    );
  }

  Future<void> setOnboardingDone() async {
    onboardingDone = true;
    await _store.record(_onboardingKey).put(_db, true);
  }

  Future<void> setVpnPrimerShown() async {
    vpnPrimerShown = true;
    await _store.record(_vpnPrimerKey).put(_db, true);
  }

  Future<void> setNotificationPrimerShown() async {
    notificationPrimerShown = true;
    await _store.record(_notificationPrimerKey).put(_db, true);
  }

  Future<void> setSelectedHostId(String? id) async {
    selectedHostId = id;
    final record = _store.record(_selectedHostKey);
    await (id == null ? record.delete(_db) : record.put(_db, id));
  }

  Future<void> setFallbackDeviceId(String id) async {
    fallbackDeviceId = id;
    await _store.record(_deviceIdKey).put(_db, id);
  }
}
