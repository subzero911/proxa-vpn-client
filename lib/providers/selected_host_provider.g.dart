// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'selected_host_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// ID выбранного хоста; null — автоматический (случайный) выбор.

@ProviderFor(SelectedHost)
final selectedHostProvider = SelectedHostProvider._();

/// ID выбранного хоста; null — автоматический (случайный) выбор.
final class SelectedHostProvider
    extends $NotifierProvider<SelectedHost, String?> {
  /// ID выбранного хоста; null — автоматический (случайный) выбор.
  SelectedHostProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'selectedHostProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$selectedHostHash();

  @$internal
  @override
  SelectedHost create() => SelectedHost();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String?>(value),
    );
  }
}

String _$selectedHostHash() => r'7c3a3405dc38ef65b2dbf82fdb65a557eac8b5ce';

/// ID выбранного хоста; null — автоматический (случайный) выбор.

abstract class _$SelectedHost extends $Notifier<String?> {
  String? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<String?, String?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<String?, String?>,
              String?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
