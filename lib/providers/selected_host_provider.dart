import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'core_providers.dart';

part 'selected_host_provider.g.dart';

/// ID выбранного хоста; null — автоматический (случайный) выбор.
@Riverpod(keepAlive: true)
class SelectedHost extends _$SelectedHost {
  @override
  String? build() => ref.watch(appStorageProvider).selectedHostId;

  Future<void> select(String? id) async {
    state = id;
    await ref.read(appStorageProvider).setSelectedHostId(id);
  }
}
