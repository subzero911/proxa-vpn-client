import 'package:json_annotation/json_annotation.dart';

part 'payment_models.g.dart';

/// Тариф из `GET /payments/plans`; сервер отдаёт словарь `{ключ: {label, days, price}}`,
/// ключ подставляется в [fromJson] отдельным полем.
@JsonSerializable(fieldRename: FieldRename.snake, createToJson: false)
class PaymentPlan {
  const PaymentPlan({required this.key, required this.label, required this.days, required this.price});

  factory PaymentPlan.fromJson(Map<String, dynamic> json) => _$PaymentPlanFromJson(json);

  /// Ключ тарифа (`7d`, `30d`, `test_3days`), его же принимает `POST /payments/`.
  final String key;
  final String label;
  final int days;

  /// Цена в рублях.
  final int price;
}

/// Ответ `POST /payments/`: ссылка на оплату и ID платежа.
@JsonSerializable(fieldRename: FieldRename.snake, createToJson: false)
class PaymentCreated {
  const PaymentCreated({required this.confirmationUrl, required this.paymentId});

  factory PaymentCreated.fromJson(Map<String, dynamic> json) => _$PaymentCreatedFromJson(json);

  final String confirmationUrl;
  final String paymentId;
}

enum PaymentStatus { pending, succeeded, canceled, refunded }

/// Ответ `GET /payments/{id}/status`.
@JsonSerializable(fieldRename: FieldRename.snake, createToJson: false)
class PaymentStatusResponse {
  const PaymentStatusResponse({required this.status});

  factory PaymentStatusResponse.fromJson(Map<String, dynamic> json) => _$PaymentStatusResponseFromJson(json);

  /// Неизвестный статус считаем незавершённым платежом.
  @JsonKey(unknownEnumValue: PaymentStatus.pending)
  final PaymentStatus status;
}
