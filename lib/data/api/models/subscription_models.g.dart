// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'subscription_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

TrialInfo _$TrialInfoFromJson(Map<String, dynamic> json) => TrialInfo(
  isActive: json['is_active'] as bool,
  inCooldown: json['in_cooldown'] as bool,
  trialEndsAt: json['trial_ends_at'] == null
      ? null
      : DateTime.parse(json['trial_ends_at'] as String),
  cooldownEndsAt: json['cooldown_ends_at'] == null
      ? null
      : DateTime.parse(json['cooldown_ends_at'] as String),
);

SubscriptionStatus _$SubscriptionStatusFromJson(Map<String, dynamic> json) =>
    SubscriptionStatus(
      isActive: json['is_active'] as bool,
      expiresAt: json['expires_at'] == null
          ? null
          : DateTime.parse(json['expires_at'] as String),
      daysLeft: (json['days_left'] as num?)?.toInt(),
      trial: json['trial'] == null
          ? null
          : TrialInfo.fromJson(json['trial'] as Map<String, dynamic>),
    );

SubscriptionLink _$SubscriptionLinkFromJson(Map<String, dynamic> json) =>
    SubscriptionLink(subscriptionUrl: json['subscription_url'] as String?);
