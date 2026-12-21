// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'payment_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PaymentPlan _$PaymentPlanFromJson(Map<String, dynamic> json) => PaymentPlan(
  key: json['key'] as String,
  label: json['label'] as String,
  days: (json['days'] as num).toInt(),
  price: (json['price'] as num).toInt(),
);

PaymentCreated _$PaymentCreatedFromJson(Map<String, dynamic> json) =>
    PaymentCreated(
      confirmationUrl: json['confirmation_url'] as String,
      paymentId: json['payment_id'] as String,
    );

PaymentStatusResponse _$PaymentStatusResponseFromJson(
  Map<String, dynamic> json,
) => PaymentStatusResponse(
  status: $enumDecode(
    _$PaymentStatusEnumMap,
    json['status'],
    unknownValue: PaymentStatus.pending,
  ),
);

const _$PaymentStatusEnumMap = {
  PaymentStatus.pending: 'pending',
  PaymentStatus.succeeded: 'succeeded',
  PaymentStatus.canceled: 'canceled',
  PaymentStatus.refunded: 'refunded',
};
