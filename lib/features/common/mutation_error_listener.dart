import 'package:flutter_riverpod/experimental/mutation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/errors.dart';

/// Показывает SnackBar при ошибке любой из [mutations].
class MutationErrorListener extends ConsumerWidget {
  const MutationErrorListener({super.key, required this.mutations, required this.child});

  final List<Mutation<Object?>> mutations;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    for (final mutation in mutations) {
      ref.listen(mutation, (_, next) {
        if (next is MutationError) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(errorText(next.error))));
        }
      });
    }
    return child;
  }
}
