import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:proxa_vpn_mobile/domain/subscription_state.dart';
import 'package:proxa_vpn_mobile/providers/core_providers.dart';
import 'package:proxa_vpn_mobile/providers/paywall_provider.dart';
import 'package:proxa_vpn_mobile/providers/subscription_provider.dart';

import 'fake_api_client.dart';
import 'fake_subscription.dart';

/// Подмены для тестов оплаты: API, подписка, опрос без пауз и «браузер», запоминающий открытые ссылки.
class PaymentTestEnv {
  PaymentTestEnv({
    required this.api,
    this.subscriptionState = const NoUser(),
    this.afterRefresh,
    this.polling = const PaymentPolling(statusInterval: Duration.zero, confirmInterval: Duration.zero),
    this.canLaunch = true,
  });

  final FakeApiClient api;

  /// Состояние подписки до оплаты и после [Subscription.refresh] (если задано).
  final SubscriptionState subscriptionState;
  final SubscriptionState? afterRefresh;
  final PaymentPolling polling;
  final bool canLaunch;

  /// Ссылки, которые приложение пыталось открыть в браузере.
  final launched = <Uri>[];

  /// Сколько раз обновлялась подписка.
  var refreshes = 0;

  /// Для тестов провайдеров; создаётся при первом обращении внутри теста.
  late final container = ProviderContainer.test(overrides: overrides);

  List<Override> get overrides => [
    apiClientProvider.overrideWithValue(api),
    userIdProvider.overrideWithValue('ios-test'),
    paymentPollingProvider.overrideWithValue(polling),
    urlLauncherProvider.overrideWithValue((url) async {
      launched.add(url);
      return canLaunch;
    }),
    subscriptionProvider.overrideWith(
      () => FakeSubscription(subscriptionState, afterRefresh: afterRefresh, onRefresh: () => refreshes++),
    ),
  ];
}
