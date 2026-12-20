// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'vpn_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Управляет нативным VPN через flutter_vless.

@ProviderFor(Vpn)
final vpnProvider = VpnProvider._();

/// Управляет нативным VPN через flutter_vless.
final class VpnProvider extends $NotifierProvider<Vpn, VpnState> {
  /// Управляет нативным VPN через flutter_vless.
  VpnProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'vpnProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$vpnHash();

  @$internal
  @override
  Vpn create() => Vpn();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(VpnState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<VpnState>(value),
    );
  }
}

String _$vpnHash() => r'96d635c792d68642dd33582a175ba77fb95b339a';

/// Управляет нативным VPN через flutter_vless.

abstract class _$Vpn extends $Notifier<VpnState> {
  VpnState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<VpnState, VpnState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<VpnState, VpnState>,
              VpnState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
