// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'subscription_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Подписка пользователя и список хостов из панели.

@ProviderFor(Subscription)
final subscriptionProvider = SubscriptionProvider._();

/// Подписка пользователя и список хостов из панели.
final class SubscriptionProvider
    extends $AsyncNotifierProvider<Subscription, SubscriptionState> {
  /// Подписка пользователя и список хостов из панели.
  SubscriptionProvider._()
    : super(
        from: null,
        argument: null,
        retry: noRetry,
        name: r'subscriptionProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$subscriptionHash();

  @$internal
  @override
  Subscription create() => Subscription();
}

String _$subscriptionHash() => r'cfb03282754ac28f8d3b43769e8830a966cea335';

/// Подписка пользователя и список хостов из панели.

abstract class _$Subscription extends $AsyncNotifier<SubscriptionState> {
  FutureOr<SubscriptionState> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<SubscriptionState>, SubscriptionState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<SubscriptionState>, SubscriptionState>,
              AsyncValue<SubscriptionState>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
