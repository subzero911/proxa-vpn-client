// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'paywall_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(paymentPolling)
final paymentPollingProvider = PaymentPollingProvider._();

final class PaymentPollingProvider
    extends $FunctionalProvider<PaymentPolling, PaymentPolling, PaymentPolling>
    with $Provider<PaymentPolling> {
  PaymentPollingProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'paymentPollingProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$paymentPollingHash();

  @$internal
  @override
  $ProviderElement<PaymentPolling> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PaymentPolling create(Ref ref) {
    return paymentPolling(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PaymentPolling value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PaymentPolling>(value),
    );
  }
}

String _$paymentPollingHash() => r'854ca0559079f28ac30cdb1e37e237ac21b2d865';

/// Открывает страницу оплаты в системном браузере: СБП и банковские приложения надёжнее работают там, чем во встроенной вкладке.

@ProviderFor(urlLauncher)
final urlLauncherProvider = UrlLauncherProvider._();

/// Открывает страницу оплаты в системном браузере: СБП и банковские приложения надёжнее работают там, чем во встроенной вкладке.

final class UrlLauncherProvider
    extends $FunctionalProvider<UrlLauncher, UrlLauncher, UrlLauncher>
    with $Provider<UrlLauncher> {
  /// Открывает страницу оплаты в системном браузере: СБП и банковские приложения надёжнее работают там, чем во встроенной вкладке.
  UrlLauncherProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'urlLauncherProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$urlLauncherHash();

  @$internal
  @override
  $ProviderElement<UrlLauncher> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  UrlLauncher create(Ref ref) {
    return urlLauncher(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(UrlLauncher value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<UrlLauncher>(value),
    );
  }
}

String _$urlLauncherHash() => r'8a4c37a7908beb0d2a6fe96c86b60a04f639868a';

/// Ожидающий оплаты платёж; пока он задан, экран оплаты опрашивает его статус.

@ProviderFor(PendingPayment)
final pendingPaymentProvider = PendingPaymentProvider._();

/// Ожидающий оплаты платёж; пока он задан, экран оплаты опрашивает его статус.
final class PendingPaymentProvider
    extends $NotifierProvider<PendingPayment, PaymentAttempt?> {
  /// Ожидающий оплаты платёж; пока он задан, экран оплаты опрашивает его статус.
  PendingPaymentProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pendingPaymentProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pendingPaymentHash();

  @$internal
  @override
  PendingPayment create() => PendingPayment();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PaymentAttempt? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PaymentAttempt?>(value),
    );
  }
}

String _$pendingPaymentHash() => r'b0b47c88d0bc7fa67f978a48fb763ad4c516ad5c';

/// Ожидающий оплаты платёж; пока он задан, экран оплаты опрашивает его статус.

abstract class _$PendingPayment extends $Notifier<PaymentAttempt?> {
  PaymentAttempt? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<PaymentAttempt?, PaymentAttempt?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<PaymentAttempt?, PaymentAttempt?>,
              PaymentAttempt?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Тарифы с сервера для экрана оплаты.

@ProviderFor(paymentPlans)
final paymentPlansProvider = PaymentPlansProvider._();

/// Тарифы с сервера для экрана оплаты.

final class PaymentPlansProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<PaymentPlan>>,
          List<PaymentPlan>,
          FutureOr<List<PaymentPlan>>
        >
    with
        $FutureModifier<List<PaymentPlan>>,
        $FutureProvider<List<PaymentPlan>> {
  /// Тарифы с сервера для экрана оплаты.
  PaymentPlansProvider._()
    : super(
        from: null,
        argument: null,
        retry: noRetry,
        name: r'paymentPlansProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$paymentPlansHash();

  @$internal
  @override
  $FutureProviderElement<List<PaymentPlan>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<PaymentPlan>> create(Ref ref) {
    return paymentPlans(ref);
  }
}

String _$paymentPlansHash() => r'ff3fb880ee57da04c9f927825a7254a8ba8793d5';

/// Статус платежа раз в [PaymentPolling.statusInterval], пока он не завершится.
/// Сетевые сбои считаются «ещё не оплачен»; если лимит попыток исчерпан — [PaymentTimeout].
/// Опрос останавливается, когда экран ожидания перестаёт слушать провайдер.

@ProviderFor(paymentStatus)
final paymentStatusProvider = PaymentStatusFamily._();

/// Статус платежа раз в [PaymentPolling.statusInterval], пока он не завершится.
/// Сетевые сбои считаются «ещё не оплачен»; если лимит попыток исчерпан — [PaymentTimeout].
/// Опрос останавливается, когда экран ожидания перестаёт слушать провайдер.

final class PaymentStatusProvider
    extends
        $FunctionalProvider<
          AsyncValue<PaymentStatus>,
          PaymentStatus,
          Stream<PaymentStatus>
        >
    with $FutureModifier<PaymentStatus>, $StreamProvider<PaymentStatus> {
  /// Статус платежа раз в [PaymentPolling.statusInterval], пока он не завершится.
  /// Сетевые сбои считаются «ещё не оплачен»; если лимит попыток исчерпан — [PaymentTimeout].
  /// Опрос останавливается, когда экран ожидания перестаёт слушать провайдер.
  PaymentStatusProvider._({
    required PaymentStatusFamily super.from,
    required String super.argument,
  }) : super(
         retry: noRetry,
         name: r'paymentStatusProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$paymentStatusHash();

  @override
  String toString() {
    return r'paymentStatusProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<PaymentStatus> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<PaymentStatus> create(Ref ref) {
    final argument = this.argument as String;
    return paymentStatus(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is PaymentStatusProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$paymentStatusHash() => r'5fb30244345ee8c9f66161108e1bc1441010a307';

/// Статус платежа раз в [PaymentPolling.statusInterval], пока он не завершится.
/// Сетевые сбои считаются «ещё не оплачен»; если лимит попыток исчерпан — [PaymentTimeout].
/// Опрос останавливается, когда экран ожидания перестаёт слушать провайдер.

final class PaymentStatusFamily extends $Family
    with $FunctionalFamilyOverride<Stream<PaymentStatus>, String> {
  PaymentStatusFamily._()
    : super(
        retry: noRetry,
        name: r'paymentStatusProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Статус платежа раз в [PaymentPolling.statusInterval], пока он не завершится.
  /// Сетевые сбои считаются «ещё не оплачен»; если лимит попыток исчерпан — [PaymentTimeout].
  /// Опрос останавливается, когда экран ожидания перестаёт слушать провайдер.

  PaymentStatusProvider call(String paymentId) =>
      PaymentStatusProvider._(argument: paymentId, from: this);

  @override
  String toString() => r'paymentStatusProvider';
}
