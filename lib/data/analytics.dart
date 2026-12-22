import 'dart:async';

import 'package:amplitude_flutter/amplitude.dart';
import 'package:amplitude_flutter/autocapture/autocapture.dart';
import 'package:amplitude_flutter/configuration.dart';
import 'package:amplitude_flutter/events/base_event.dart';
import 'package:amplitude_flutter/events/identify.dart';
import 'package:amplitude_flutter/observers/amplitude_navigator_observer.dart';
import 'package:flutter/widgets.dart';

import '../core/config.dart';
import 'device_id.dart';

/// События аналитики, единые с ботом там, где сценарии совпадают.
abstract final class AnalyticsEvents {
  static const appStarted = 'app_started';
  static const onboardingCompleted = 'onboarding_completed';
  static const plansOpened = 'plans_opened';
  static const trialRequested = 'trial_requested';
  static const trialCooldownHit = 'trial_cooldown_hit';
  static const trialAlreadyUsed = 'trial_already_used';
  static const trialActivated = 'trial_activated';
  static const trialFailed = 'trial_failed';
  static const paymentInitiated = 'payment_initiated';
  static const paymentCreationFailed = 'payment_creation_failed';
  static const paymentPageUnavailable = 'payment_page_unavailable';
  static const paymentSuccessful = 'payment_successful';
  static const paymentCanceled = 'payment_canceled';
  static const paymentRefunded = 'payment_refunded';
  static const paymentTimeout = 'payment_timeout';
  static const paymentActivationFailed = 'payment_activation_failed';
}

/// Тестируемый фасад аналитики: при выключенном Amplitude все вызовы безопасно игнорируются.
abstract interface class Analytics {
  List<NavigatorObserver> get navigatorObservers;

  void identify(String userId, Map<String, Object> properties);

  void capture(String event, [Map<String, Object?> properties = const {}]);
}

final class NoopAnalytics implements Analytics {
  const NoopAnalytics();

  @override
  List<NavigatorObserver> get navigatorObservers => const [];

  @override
  void identify(String userId, Map<String, Object> properties) {}

  @override
  void capture(String event, [Map<String, Object?> properties = const {}]) {}
}

final class AmplitudeAnalytics implements Analytics {
  AmplitudeAnalytics._(this._amplitude) : _observer = AmplitudeNavigatorObserver(_amplitude);

  final Amplitude _amplitude;
  final AmplitudeNavigatorObserver _observer;

  static Future<AmplitudeAnalytics?> setup({required String apiKey}) async {
    final token = apiKey.trim();
    if (token.isEmpty) return null;

    final amplitude = Amplitude(
      Configuration(
        apiKey: token,
        autocapture: const AutocaptureOptions(screenViews: true),
      ),
    );
    if (!await amplitude.isBuilt) return null;
    return AmplitudeAnalytics._(amplitude);
  }

  @override
  List<NavigatorObserver> get navigatorObservers => [_observer];

  @override
  void identify(String userId, Map<String, Object> properties) {
    final identify = Identify();
    for (final MapEntry(:key, :value) in properties.entries) {
      identify.set(key, value);
    }
    try {
      unawaited(_guard('identify', () async {
        await _amplitude.setUserId(userId);
        await _amplitude.identify(identify);
      }));
    } catch (error) {
      debugPrint('Analytics: ошибка identify: $error');
    }
  }

  @override
  void capture(String event, [Map<String, Object?> properties = const {}]) {
    final compacted = <String, Object>{for (final MapEntry(:key, :value) in properties.entries) key: ?value};
    try {
      unawaited(
        _guard(event, () => _amplitude.track(BaseEvent(event, eventProperties: compacted))),
      );
    } catch (error) {
      debugPrint('Analytics: ошибка capture события "$event": $error');
    }
  }

  static Future<void> _guard(String event, Future<void> Function() send) async {
    try {
      await send();
    } catch (error) {
      debugPrint('Analytics: ошибка отправки "$event": $error');
    }
  }
}

/// Создаёт Amplitude при заданном ключе; иначе приложение работает без аналитики.
Future<Analytics> createAnalytics(DeviceIdentity device) async {
  if (AppConfig.amplitudeApiKey.trim().isEmpty) {
    debugPrint('Analytics: AMPLITUDE_API_KEY не задан, аналитика отключена');
    return const NoopAnalytics();
  }

  try {
    final analytics = await AmplitudeAnalytics.setup(apiKey: AppConfig.amplitudeApiKey);
    if (analytics == null) return const NoopAnalytics();

    analytics.identify(device.userId, {
      'platform': device.platform,
      'os': device.os,
      'os_version': device.osVersion,
      'device_model': device.model,
    });
    analytics.capture(AnalyticsEvents.appStarted, {'platform': device.platform});
    return analytics;
  } catch (error) {
    debugPrint('Analytics: ошибка инициализации Amplitude: $error');
    return const NoopAnalytics();
  }
}
