import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../models/game_data.dart';
import '../models/saved_comparison.dart';
import '../state/providers.dart';
import '../widgets/game_data_gate.dart';
import '../widgets/page_frame.dart';

/// The comparisons the user saved. They are stored with the account, so
/// they also appear on the user's other devices.
class FavouritesScreen extends ConsumerWidget {
  const FavouritesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Favourites')),
      body: GameDataGate(
        builder: (context, data) {
          final favourites = ref.watch(favouritesProvider);
          final list = favourites.value;
          if (list == null) {
            return switch (favourites) {
              AsyncError(:final error) => _Message(
                text: 'Could not load your favourites. $error',
                onRetry: () => ref.invalidate(favouritesProvider),
              ),
              _ => const Center(child: CircularProgressIndicator()),
            };
          }
          if (list.isEmpty) {
            return const _Message(
              text: 'No favourites yet. Tap the star on a comparison to save it.',
            );
          }
          return PageFrame(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                for (final f in list) _FavouriteTile(favourite: f, data: data),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _FavouriteTile extends StatelessWidget {
  const _FavouriteTile({required this.favourite, required this.data});

  final SavedComparison favourite;
  final GameData data;

  @override
  Widget build(BuildContext context) {
    final champion = findChampion(data.champions, favourite.championId);
    // An item removed in a later patch shows its ID.
    final a = findItem(data.items, favourite.itemA)?.name ?? favourite.itemA;
    final b = findItem(data.items, favourite.itemB)?.name ?? favourite.itemB;
    return Card(
      child: ListTile(
        leading: GameIcon(
          url: champion?.imageUrl ?? '',
          semanticLabel: champion?.name,
        ),
        title: Text('$a vs $b'),
        subtitle: Text(champion?.name ?? favourite.championId),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => context.go(favourite.location),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.text, this.onRetry});

  final String text;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(text, textAlign: TextAlign.center),
            if (onRetry != null) ...[
              const SizedBox(height: 16),
              FilledButton(onPressed: onRetry, child: const Text('Try again')),
            ],
          ],
        ),
      ),
    );
  }
}
