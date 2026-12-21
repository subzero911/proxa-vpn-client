import 'package:mockito/mockito.dart';

import 'mocks.mocks.dart';

/// Проверяет одно событие без свойств.
void verifyAnalyticsEvent(MockAnalytics analytics, String event) {
  verify(analytics.capture(event, any)).called(1);
}

/// Возвращает свойства единственного вызова события.
Map<String, Object?> verifyAnalyticsEventProperties(MockAnalytics analytics, String event) {
  final captured = verify(analytics.capture(event, captureAny)).captured;
  return (captured.single as Map).cast<String, Object?>();
}

/// Проверяет, что событие не отправлялось.
void verifyNoAnalyticsEvent(MockAnalytics analytics, String event) {
  verifyNever(analytics.capture(event, any));
}
