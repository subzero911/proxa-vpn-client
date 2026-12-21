import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:posthog_flutter/posthog_flutter.dart';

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

/// Тестируемый фасад аналитики: при выключенном PostHog все вызовы безопасно игнорируются.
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

final class PosthogAnalytics implements Analytics {
  PosthogAnalytics._();

  final _observer = PosthogObserver();

  static Future<PosthogAnalytics?> setup({required String apiKey, required String host}) async {
    final token = apiKey.trim();
    if (token.isEmpty) return null;

    final config = PostHogConfig(token)
      ..host = host
      ..preloadFeatureFlags = false
      ..surveys = false
      ..disableGeoIp = true;
    await Posthog().setup(config);
    return PosthogAnalytics._();
  }

  @override
  List<NavigatorObserver> get navigatorObservers => [_observer];

  @override
  void identify(String userId, Map<String, Object> properties) {
    try {
      unawaited(_guard('identify', Posthog().identify(userId: userId, userProperties: properties)));
    } catch (error) {
      debugPrint('Analytics: ошибка identify: $error');
    }
  }

  @override
  void capture(String event, [Map<String, Object?> properties = const {}]) {
    final compacted = <String, Object>{for (final MapEntry(:key, :value) in properties.entries) key: ?value};
    try {
      unawaited(_guard(event, Posthog().capture(eventName: event, properties: compacted)));
    } catch (error) {
      debugPrint('Analytics: ошибка capture события "$event": $error');
    }
  }

  static Future<void> _guard(String event, Future<void> future) async {
    try {
      await future;
    } catch (error) {
      debugPrint('Analytics: ошибка отправки "$event": $error');
    }
  }
}

/// Создаёт PostHog при заданном ключе; иначе приложение работает без аналитики.
Future<Analytics> createAnalytics(DeviceIdentity device) async {
  if (AppConfig.posthogApiKey.trim().isEmpty) {
    debugPrint('Analytics: POSTHOG_API_KEY не задан, аналитика отключена');
    return const NoopAnalytics();
  }

  try {
    final analytics = await PosthogAnalytics.setup(apiKey: AppConfig.posthogApiKey, host: AppConfig.posthogHost);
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
    debugPrint('Analytics: ошибка инициализации PostHog: $error');
    return const NoopAnalytics();
  }
}
