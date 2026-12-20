import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'core_providers.dart';

part 'onboarding_provider.g.dart';

/// Флаг пройденного онбординга.
@Riverpod(keepAlive: true)
class OnboardingDone extends _$OnboardingDone {
  @override
  bool build() => ref.watch(appStorageProvider).onboardingDone;

  Future<void> complete() async {
    await ref.read(appStorageProvider).setOnboardingDone();
    state = true;
  }
}
