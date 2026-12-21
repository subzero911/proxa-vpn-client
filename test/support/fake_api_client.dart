import 'package:proxa_vpn_mobile/data/api/api_client.dart';
import 'package:proxa_vpn_mobile/data/api/models/payment_models.dart';
import 'package:proxa_vpn_mobile/data/api/models/subscription_models.dart';

const _link =
    'vless://b831381d-6324-4d53-ad4f-8cda48b30811@nl.example.com:443?security=tls&type=xhttp&path=%2Fxh#NL';

/// Фейковый API для тестов оплаты.
///
/// Ответы [paymentStatuses] и [subscriptionStatuses] — очереди: по одному на вызов,
/// последний элемент повторяется. Элемент-ошибка (не результат) выбрасывается как исключение.
class FakeApiClient implements ApiClient {
  FakeApiClient({
    this.plansResult = const [],
    this.created = const PaymentCreated(confirmationUrl: 'https://pay.example/x', paymentId: 'pay-1'),
    this.paymentStatuses = const [PaymentStatus.pending],
    this.subscriptionStatuses = const [],
    this.plansError,
    this.createError,
  });

  final List<PaymentPlan> plansResult;
  final PaymentCreated created;
  final List<Object> paymentStatuses;
  final List<Object> subscriptionStatuses;
  final Object? plansError;
  final Object? createError;

  final createdPayments = <({String userId, String planKey})>[];
  var plansCalls = 0;
  var paymentStatusCalls = 0;
  var statusCalls = 0;

  T _next<T>(List<T> queue, int call) => queue[call < queue.length ? call : queue.length - 1];

  @override
  Future<List<PaymentPlan>> plans() async {
    plansCalls++;
    return switch (plansError) {
      final error? => throw error,
      _ => plansResult,
    };
  }

  @override
  Future<PaymentCreated> createPayment(String userId, String planKey) async {
    if (createError case final error?) throw error;
    createdPayments.add((userId: userId, planKey: planKey));
    return created;
  }

  @override
  Future<PaymentStatus> paymentStatus(String userId, String paymentId) async =>
      switch (_next(paymentStatuses, paymentStatusCalls++)) {
        PaymentStatus status => status,
        final error => throw error,
      };

  @override
  Future<SubscriptionStatus> status(String userId) async => switch (_next(subscriptionStatuses, statusCalls++)) {
    SubscriptionStatus status => status,
    final error => throw error,
  };

  @override
  Future<String?> subscriptionUrl(String userId) async => 'https://panel.example.com/sub/token';

  @override
  Future<String> downloadSubscription(String url) async => _link;

  @override
  Future<void> startTrial(String userId) async {}
}
