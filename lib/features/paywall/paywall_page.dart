import 'package:flutter_riverpod/experimental/mutation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/config.dart';
import '../../core/errors.dart';
import '../../data/analytics.dart';
import '../../data/api/api_errors.dart';
import '../../data/api/models/payment_models.dart';
import '../../providers/core_providers.dart';
import '../../providers/paywall_provider.dart';
import '../common/mutation_error_listener.dart';

abstract final class PaywallKeys {
  static const plansError = ValueKey('paywall_plans_error');
  static const retryPlans = ValueKey('paywall_retry_plans');
  static const waitingCard = ValueKey('paywall_waiting_card');
  static const reopenPayment = ValueKey('paywall_reopen_payment');
  static const cancelWaiting = ValueKey('paywall_cancel_waiting');
  static const checkPayment = ValueKey('paywall_check_payment');

  static ValueKey planCard(String planKey) => ValueKey('paywall_plan_$planKey');
  static ValueKey buyButton(String planKey) => ValueKey('paywall_buy_$planKey');
}

class PaywallPage extends ConsumerStatefulWidget {
  const PaywallPage({super.key});

  @override
  ConsumerState<PaywallPage> createState() => _PaywallPageState();
}

class _PaywallPageState extends ConsumerState<PaywallPage> {
  @override
  void initState() {
    super.initState();
    ref.read(analyticsProvider).capture(AnalyticsEvents.plansOpened, {'show_test': AppConfig.showTestPlan});
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final pending = ref.watch(pendingPaymentProvider);

    ref.listen(confirmPaymentMutation, (_, next) {
      switch (next) {
        case MutationSuccess(value: true):
          ref.read(pendingPaymentProvider.notifier).clear();
          _showMessage(context, 'Оплата прошла успешно! Подписка активирована', positive: true);
          context.pop();
        case MutationError():
          // Текст ошибки покажет MutationErrorListener; возвращаемся к списку тарифов.
          ref.read(pendingPaymentProvider.notifier).clear();
        default:
          break;
      }
    });
    ref.listen(checkSubscriptionMutation, (_, next) {
      if (next case MutationSuccess(:final value)) {
        _showMessage(context, value ? 'Подписка активна' : 'Активной подписки пока нет', positive: value);
        if (value) context.pop();
      }
    });

    return MutationErrorListener(
      mutations: [purchaseMutation, reopenPaymentMutation, confirmPaymentMutation, checkSubscriptionMutation],
      child: Scaffold(
        appBar: AppBar(title: Text('ПОДПИСКА', style: mono(textTheme.titleLarge))),
        body: SafeArea(
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const .all(24),
                sliver: SliverList.list(
                  children: [
                    Text('Полный доступ', style: mono(textTheme.headlineSmall)?.copyWith(color: scheme.primary)),
                    const SizedBox(height: 8),
                    Text(
                      'Все серверы, без ограничений по трафику. Оплата разовая, без автопродления.',
                      style: textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                    const SizedBox(height: 24),
                    if (pending != null)
                      _WaitingCard(attempt: pending)
                    else ...[
                      ...switch (ref.watch(paymentPlansProvider)) {
                        AsyncData(:final value) => value.map((plan) => _PlanCard(plan: plan)),
                        AsyncError(:final error) => [_PaywallError(message: errorText(error))],
                        _ => [const Center(child: CircularProgressIndicator())],
                      },
                      const SizedBox(height: 16),
                      const _CheckButton(),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

void _showMessage(BuildContext context, String text, {bool positive = false}) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(positive ? positiveSnackBar(context, text) : SnackBar(content: Text(text)));

class _PlanCard extends ConsumerWidget {
  const _PlanCard({required this.plan});

  final PaymentPlan plan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final purchasePending = ref.watch(purchaseMutation) is MutationPending;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      key: PaywallKeys.planCard(plan.key),
      child: Padding(
        padding: const .symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: .start,
                spacing: 4,
                children: [
                  Text(plan.label, style: textTheme.titleMedium),
                  Text('${plan.price} ₽', style: mono(textTheme.bodyLarge)),
                ],
              ),
            ),
            FilledButton(
              key: PaywallKeys.buyButton(plan.key),
              onPressed: purchasePending ? null : () => runMutation(purchaseMutation, ref, (tsx) => purchase(tsx, plan)),
              child: const Text('Купить'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Страница оплаты открыта в браузере: опрашиваем сервер, пока платёж не завершится.
class _WaitingCard extends ConsumerWidget {
  const _WaitingCard({required this.attempt});

  final PaymentAttempt attempt;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final confirming = ref.watch(confirmPaymentMutation) is MutationPending;
    final reopening = ref.watch(reopenPaymentMutation) is MutationPending;
    final textTheme = Theme.of(context).textTheme;

    ref.listen(paymentStatusProvider(attempt.payment.paymentId), (_, next) {
      switch (next) {
        case AsyncData(value: PaymentStatus.succeeded):
          runMutation(confirmPaymentMutation, ref, confirmPayment);
        case AsyncData(value: PaymentStatus.canceled || PaymentStatus.refunded):
          _stopWaiting(context, ref, const PaymentCanceled());
        case AsyncError(:final error):
          _stopWaiting(context, ref, error);
        default:
          break;
      }
    });

    return Card(
      key: PaywallKeys.waitingCard,
      child: Padding(
        padding: const .all(16),
        child: Column(
          spacing: 12,
          crossAxisAlignment: .stretch,
          children: [
            Row(
              spacing: 12,
              children: [
                const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2)),
                Expanded(
                  child: Text(
                    confirming ? 'Подтверждаем оплату…' : 'Ожидаем оплату…',
                    style: textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            Text(
              'Завершите оплату в браузере и вернитесь в приложение — подписка активируется автоматически.',
              style: textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
            if (!confirming) ...[
              FilledButton.tonal(
                key: PaywallKeys.reopenPayment,
                onPressed: reopening ? null : () => runMutation(reopenPaymentMutation, ref, reopenPayment),
                child: const Text('Открыть страницу оплаты'),
              ),
              TextButton(
                key: PaywallKeys.cancelWaiting,
                onPressed: () => ref.read(pendingPaymentProvider.notifier).clear(),
                child: const Text('Отмена'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Платёж не прошёл: показываем причину и возвращаемся к списку тарифов.
void _stopWaiting(BuildContext context, WidgetRef ref, Object reason) {
  _showMessage(context, errorText(reason));
  ref.read(pendingPaymentProvider.notifier).clear();
}

class _PaywallError extends ConsumerWidget {
  const _PaywallError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(
    key: PaywallKeys.plansError,
    spacing: 8,
    children: [
      Text(message, textAlign: .center, style: TextStyle(color: Theme.of(context).colorScheme.error)),
      TextButton(
        key: PaywallKeys.retryPlans,
        onPressed: () => ref.invalidate(paymentPlansProvider),
        child: const Text('Повторить'),
      ),
    ],
  );
}

/// Для случая, когда оплата прошла уже после закрытия экрана ожидания.
class _CheckButton extends ConsumerWidget {
  const _CheckButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending = ref.watch(checkSubscriptionMutation) is MutationPending;
    return TextButton(
      key: PaywallKeys.checkPayment,
      onPressed: pending ? null : () => runMutation(checkSubscriptionMutation, ref, checkSubscription),
      child: Text(pending ? 'Проверка...' : 'Проверить оплату'),
    );
  }
}
