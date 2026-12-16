import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../models/game_data.dart';
import '../state/providers.dart';
import '../widgets/game_data_gate.dart';
import '../widgets/page_frame.dart';

/// The comparisons the user saved. They stay on the device.
class FavouritesScreen extends ConsumerWidget {
  const FavouritesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Favourites')),
      body: GameDataGate(
        builder: (context, data) {
          final favourites = ref.watch(favouritesProvider);
          if (favourites.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'No favourites yet. Tap the star on a comparison to save it.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          return PageFrame(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                for (final f in favourites)
                  Card(
                    child: ListTile(
                      leading: GameIcon(
                        url: findChampion(data.champions, f.championId)?.imageUrl ?? '',
                      ),
                      // An item removed in a later patch shows its ID.
                      title: Text(
                        '${findItem(data.items, f.itemA)?.name ?? f.itemA}'
                        ' vs ${findItem(data.items, f.itemB)?.name ?? f.itemB}',
                      ),
                      subtitle: Text(
                        findChampion(data.champions, f.championId)?.name ??
                            f.championId,
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.go(f.location),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
