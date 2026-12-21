import 'package:flutter_test/flutter_test.dart';
import 'package:proxa_vpn_mobile/data/api/models/payment_models.dart';
import 'package:proxa_vpn_mobile/domain/payment_plans.dart';

const _plans = [
  PaymentPlan(key: '365d', label: '1 год', days: 365, price: 2999),
  PaymentPlan(key: 'test_3days', label: '3 дня', days: 3, price: 1),
  PaymentPlan(key: '30d', label: '1 месяц', days: 30, price: 399),
  PaymentPlan(key: '7d', label: '1 неделя', days: 7, price: 149),
];

void main() {
  test('тестовый тариф скрыт, остальные — по возрастанию срока', () {
    expect(visiblePlans(_plans, showTest: false).map((p) => p.key), ['7d', '30d', '365d']);
  });

  test('с флагом тестовый тариф показывается в порядке срока', () {
    expect(visiblePlans(_plans, showTest: true).map((p) => p.key), ['test_3days', '7d', '30d', '365d']);
  });

  test('исходный список не меняется', () {
    visiblePlans(_plans, showTest: true);

    expect(_plans.first.key, '365d');
  });
}
