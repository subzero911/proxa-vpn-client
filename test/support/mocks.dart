import 'package:mockito/annotations.dart';
import 'package:proxa_vpn_mobile/data/analytics.dart';
import 'package:proxa_vpn_mobile/data/api/api_client.dart';
import 'package:proxa_vpn_mobile/data/notification_permission.dart';
import 'package:proxa_vpn_mobile/data/storage/app_storage.dart';

@GenerateNiceMocks([MockSpec<Analytics>(), MockSpec<ApiClient>(), MockSpec<AppStorage>(), MockSpec<NotificationPermission>()])
void main() {}
