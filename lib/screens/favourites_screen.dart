import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../models/game_data.dart';
import '../state/providers.dart';
import '../widgets/page_frame.dart';

/// The comparisons the user saved.
class FavouritesScreen extends ConsumerWidget {
  const FavouritesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favourites = ref.watch(favouritesProvider);
    final repository = ref.watch(gameDataRepositoryProvider);

    String name(String? n, String fallback) => n ?? fallback;

    return Scaffold(
      appBar: AppBar(title: const Text('Favourites')),
      body: PageFrame(
        child: favourites.isEmpty
            ? const Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'No favourites yet. Tap the star on a comparison to save it.',
                  textAlign: TextAlign.center,
                ),
              )
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  for (final f in favourites)
                    Card(
                      child: ListTile(
                        title: Text(
                          '${name(findItem(repository.items(), f.itemA)?.name, f.itemA)}'
                          ' vs '
                          '${name(findItem(repository.items(), f.itemB)?.name, f.itemB)}',
                        ),
                        subtitle: Text(
                          name(
                            findChampion(repository.champions(), f.championId)
                                ?.name,
                            f.championId,
                          ),
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => context.go(f.location),
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}
