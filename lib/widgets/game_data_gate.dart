import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/backend.dart';
import '../data/game_data_repository.dart';
import '../models/game_data.dart';
import '../state/providers.dart';

/// Shows [builder]'s content once the game data is there.
///
/// Before the first load: a spinner, or an error with Try again. After that
/// the content stays on screen during a refresh (with a progress bar) and
/// after a failed refresh (with a message).
class GameDataGate extends ConsumerWidget {
  const GameDataGate({super.key, required this.builder});

  final Widget Function(BuildContext context, GameData data) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(gameDataProvider);
    final data = async.value;
    void retry() => ref.read(gameDataProvider.notifier).refresh();

    if (data == null) {
      return switch (async) {
        AsyncError(:final error) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Could not load the game data. ${describeFailure(error)}',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                FilledButton(onPressed: retry, child: const Text('Try again')),
              ],
            ),
          ),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      };
    }

    return Column(
      children: [
        if (async.isLoading) const LinearProgressIndicator(),
        if (async.hasError && !async.isLoading)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Could not refresh. ${describeFailure(async.error!)}',
                  ),
                ),
                TextButton(onPressed: retry, child: const Text('Try again')),
              ],
            ),
          ),
        Expanded(child: builder(context, data)),
      ],
    );
  }
}

String describeFailure(Object error) => switch (error) {
  GameDataException(:final message) => message,
  BackendException(:final message) => message,
  _ => 'Something went wrong. Please try again.',
};
