import '../data/api/models/payment_models.dart';

/// Тарифы для показа: без тестовых (`test_*`), как в боте, по возрастанию срока.
List<PaymentPlan> visiblePlans(Iterable<PaymentPlan> plans, {required bool showTest}) =>
    plans.where((plan) => showTest || !plan.key.startsWith('test_')).toList()
      ..sort((a, b) => a.days.compareTo(b.days));
