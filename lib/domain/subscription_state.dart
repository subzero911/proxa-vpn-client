import '../data/api/models/subscription_models.dart';
import 'vpn_host.dart';

/// Состояние подписки пользователя.
sealed class SubscriptionState {
  const SubscriptionState();

  List<VpnHost> get hosts => switch (this) {
    Active(:final hosts) => hosts,
    _ => const [],
  };
}

/// Пользователя нет на сервере — доступен триал.
class NoUser extends SubscriptionState {
  const NoUser();
}

/// Подписка истекла; [trial] — информация о триале и кулдауне.
class Expired extends SubscriptionState {
  const Expired(this.trial);

  final TrialInfo? trial;
}

class Banned extends SubscriptionState {
  const Banned();
}

/// Подписка (или триал) активна.
class Active extends SubscriptionState {
  const Active({required this.hosts, this.expiresAt});

  @override
  final List<VpnHost> hosts;
  final DateTime? expiresAt;
}
