import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:proxa_vpn_mobile/domain/subscription_state.dart';
import 'package:proxa_vpn_mobile/providers/subscription_provider.dart';

/// Подписка без сети: сообщает об обновлениях через [onRefresh] и после refresh может перейти в [afterRefresh].
class FakeSubscription extends Subscription {
  FakeSubscription(this._initial, {this._afterRefresh, this._onRefresh});

  final SubscriptionState _initial;
  final SubscriptionState? _afterRefresh;
  final void Function()? _onRefresh;

  @override
  Future<SubscriptionState> build() async => _initial;

  @override
  Future<void> refresh() async {
    _onRefresh?.call();
    if (_afterRefresh case final next?) state = AsyncData(next);
  }
}
