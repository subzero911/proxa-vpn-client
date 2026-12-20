import 'package:json_annotation/json_annotation.dart';

part 'subscription_models.g.dart';

@JsonSerializable(fieldRename: FieldRename.snake, createToJson: false)
class TrialInfo {
  const TrialInfo({
    required this.isActive,
    required this.inCooldown,
    this.trialEndsAt,
    this.cooldownEndsAt,
  });

  factory TrialInfo.fromJson(Map<String, dynamic> json) => _$TrialInfoFromJson(json);

  final bool isActive;
  final bool inCooldown;
  final DateTime? trialEndsAt;
  final DateTime? cooldownEndsAt;
}

@JsonSerializable(fieldRename: FieldRename.snake, createToJson: false)
class SubscriptionStatus {
  const SubscriptionStatus({
    required this.isActive,
    this.expiresAt,
    this.daysLeft,
    this.trial,
  });

  factory SubscriptionStatus.fromJson(Map<String, dynamic> json) => _$SubscriptionStatusFromJson(json);

  final bool isActive;
  final DateTime? expiresAt;
  final int? daysLeft;
  final TrialInfo? trial;
}

@JsonSerializable(fieldRename: FieldRename.snake, createToJson: false)
class SubscriptionLink {
  const SubscriptionLink({this.subscriptionUrl});

  factory SubscriptionLink.fromJson(Map<String, dynamic> json) => _$SubscriptionLinkFromJson(json);

  final String? subscriptionUrl;
}
