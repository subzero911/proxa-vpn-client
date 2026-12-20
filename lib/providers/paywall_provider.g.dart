// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'paywall_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Продукты пейвола, отсортированные по длительности (неделя → месяц → год).

@ProviderFor(paywallProducts)
final paywallProductsProvider = PaywallProductsProvider._();

/// Продукты пейвола, отсортированные по длительности (неделя → месяц → год).

final class PaywallProductsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<AdaptyPaywallProduct>>,
          List<AdaptyPaywallProduct>,
          FutureOr<List<AdaptyPaywallProduct>>
        >
    with
        $FutureModifier<List<AdaptyPaywallProduct>>,
        $FutureProvider<List<AdaptyPaywallProduct>> {
  /// Продукты пейвола, отсортированные по длительности (неделя → месяц → год).
  PaywallProductsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'paywallProductsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$paywallProductsHash();

  @$internal
  @override
  $FutureProviderElement<List<AdaptyPaywallProduct>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<AdaptyPaywallProduct>> create(Ref ref) {
    return paywallProducts(ref);
  }
}

String _$paywallProductsHash() => r'6ddb6985a6fae4f90721e09b00de88ce2679da88';
