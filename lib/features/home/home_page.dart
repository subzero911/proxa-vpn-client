import 'package:flutter_riverpod/experimental/mutation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_vless/flutter_vless.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/router.dart';
import '../../app/theme.dart';
import '../../core/errors.dart';
import '../../core/format.dart';
import '../../domain/subscription_state.dart';
import '../../providers/selected_host_provider.dart';
import '../../providers/subscription_provider.dart';
import '../../providers/vpn_provider.dart';
import '../common/mutation_error_listener.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) => MutationErrorListener(
    mutations: [toggleVpnMutation, startTrialMutation, retrySubscriptionMutation],
    child: Scaffold(
      appBar: AppBar(
        title: Text('PROXA // VPN', style: mono(Theme.of(context).textTheme.titleLarge)),
        actions: [
          IconButton(
            tooltip: 'Серверы',
            icon: const Icon(Icons.dns_outlined),
            onPressed: () => context.push(Routes.hosts),
          ),
          IconButton(
            tooltip: 'Подписка',
            icon: const Icon(Icons.workspace_premium_outlined),
            onPressed: () => context.push(Routes.paywall),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: const SizedBox(
              width: .infinity,
              child: Padding(
                padding: .symmetric(horizontal: 24, vertical: 16),
                child: Column(
                  crossAxisAlignment: .center,
                  children: [
                    Spacer(),
                    _PowerButton(),
                    SizedBox(height: 32),
                    _StatusLine(),
                    Spacer(),
                    _SubscriptionPanel(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Большая круглая кнопка ВКЛ/ВЫКЛ.
class _PowerButton extends ConsumerWidget {
  const _PowerButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vpn = ref.watch(vpnProvider);
    final hasHosts = ref.watch(subscriptionProvider.select((s) => s.value?.hosts.isNotEmpty ?? false));
    final busy = vpn.isBusy || ref.watch(toggleVpnMutation) is MutationPending;
    final enabled = (hasHosts || vpn.isOn) && !busy;
    final scheme = Theme.of(context).colorScheme;

    final onPressed = enabled
        ? () => runMutation(toggleVpnMutation, ref, (tsx) => tsx.get(vpnProvider.notifier).toggle())
        : null;
    const icon = Icon(Icons.power_settings_new, size: 96);

    return SizedBox.square(
      dimension: 220,
      child: Stack(
        fit: .expand,
        children: [
          if (busy) CircularProgressIndicator(strokeWidth: 3, color: scheme.primary),
          Padding(
            padding: const .all(10),
            child: vpn.isConnected
                ? FilledButton(
                    style: FilledButton.styleFrom(shape: const CircleBorder()),
                    onPressed: onPressed,
                    child: icon,
                  )
                : OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      shape: const CircleBorder(),
                      side: BorderSide(color: enabled ? scheme.primary : scheme.outlineVariant, width: 2),
                    ),
                    onPressed: onPressed,
                    child: icon,
                  ),
          ),
        ],
      ),
    );
  }
}

/// Терминальная строка статуса соединения.
class _StatusLine extends ConsumerWidget {
  const _StatusLine();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vpn = ref.watch(vpnProvider);
    final selectedId = ref.watch(selectedHostProvider);
    final hosts = ref.watch(subscriptionProvider.select((s) => s.value?.hosts ?? const []));
    final selected = hosts.where((h) => h.id == selectedId).firstOrNull;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final status = switch (vpn.connection) {
      VlessConnectionState.connected => '[ CONNECTED ]',
      VlessConnectionState.connecting => '[ CONNECTING... ]',
      VlessConnectionState.disconnecting => '[ DISCONNECTING... ]',
      VlessConnectionState.disconnected || VlessConnectionState.unknown => '[ DISCONNECTED ]',
    };
    final host = vpn.isOn ? vpn.activeHost?.remark : selected?.remark ?? 'авто';

    return Column(
      spacing: 8,
      children: [
        Text(
          status,
          style: mono(textTheme.titleMedium)?.copyWith(
            color: vpn.isConnected ? scheme.primary : scheme.onSurfaceVariant,
          ),
        ),
        if (host != null) Text('> $host', style: mono(textTheme.bodyMedium)),
        if (vpn.isConnected)
          Text(
            formatDuration(vpn.duration),
            style: mono(textTheme.bodySmall)?.copyWith(color: scheme.onSurfaceVariant),
          ),
      ],
    );
  }
}

/// Состояние подписки внизу экрана.
class _SubscriptionPanel extends ConsumerWidget {
  const _SubscriptionPanel();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textStyle = mono(Theme.of(context).textTheme.bodySmall);

    return switch (ref.watch(subscriptionProvider)) {
      AsyncValue(value: Active(:final expiresAt)) => Text(
        expiresAt == null ? 'подписка активна' : 'подписка до ${formatDate(expiresAt)}',
        style: textStyle,
      ),
      AsyncValue(value: NoUser()) => const _NoSubscriptionCard(),
      AsyncValue(value: Expired(:final trial)) => _NoSubscriptionCard(
        cooldownEndsAt: trial?.inCooldown ?? false ? trial?.cooldownEndsAt : null,
      ),
      AsyncValue(value: Banned()) => Text('аккаунт заблокирован', style: textStyle),
      AsyncError(:final error) => _ErrorCard(message: errorText(error)),
      _ => const LinearProgressIndicator(),
    };
  }
}

/// Нет подписки: триал (если не в кулдауне) и переход к оплате.
class _NoSubscriptionCard extends ConsumerWidget {
  const _NoSubscriptionCard({this.cooldownEndsAt});

  final DateTime? cooldownEndsAt;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trialPending = ref.watch(startTrialMutation) is MutationPending;
    final cooldown = cooldownEndsAt;

    return Card(
      child: Padding(
        padding: const .all(16),
        child: Column(
          spacing: 12,
          crossAxisAlignment: .stretch,
          children: [
            Text(
              cooldown == null
                  ? 'Нет активной подписки'
                  : 'Пробный период снова будет доступен ${formatDate(cooldown)}',
              textAlign: .center,
            ),
            if (cooldown == null)
              FilledButton.tonal(
                onPressed: trialPending
                    ? null
                    : () => runMutation(
                        startTrialMutation,
                        ref,
                        (tsx) => tsx.get(subscriptionProvider.notifier).startTrial(),
                      ),
                child: Text(trialPending ? 'Запуск...' : 'Начать пробный период'),
              ),
            FilledButton(
              onPressed: () => context.push(Routes.paywall),
              child: const Text('Оформить подписку'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorCard extends ConsumerWidget {
  const _ErrorCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending = ref.watch(retrySubscriptionMutation) is MutationPending;
    return Column(
      spacing: 8,
      children: [
        Text(
          message,
          textAlign: .center,
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        ),
        TextButton.icon(
          onPressed: pending
              ? null
              : () => runMutation(
                  retrySubscriptionMutation,
                  ref,
                  (tsx) => tsx.get(subscriptionProvider.notifier).refresh(),
                ),
          icon: pending
              ? const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.refresh),
          label: Text(pending ? 'Проверяем…' : 'Повторить'),
        ),
      ],
    );
  }
}
