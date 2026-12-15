import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../models/game_data.dart';
import '../models/matchup.dart';
import '../models/saved_comparison.dart';
import '../state/providers.dart';
import '../widgets/page_frame.dart';
import 'not_found_screen.dart';

/// Two items side by side for one champion and the current enemy team.
///
/// It explains each option; the player decides.
class ComparisonScreen extends ConsumerWidget {
  const ComparisonScreen({
    super.key,
    required this.championId,
    required this.itemA,
    required this.itemB,
  });

  final String championId;
  final String itemA;
  final String itemB;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repository = ref.watch(gameDataRepositoryProvider);
    final champions = repository.champions();
    final champion = findChampion(champions, championId);
    final a = findItem(repository.items(), itemA);
    final b = findItem(repository.items(), itemB);
    if (champion == null || a == null || b == null) {
      return const NotFoundScreen();
    }

    final enemies = [
      for (final id in ref.watch(enemyTeamProvider)) ?findChampion(champions, id),
    ];
    final profile = EnemyProfile.of(enemies);
    final saved = SavedComparison(
      championId: championId,
      itemA: itemA,
      itemB: itemB,
    );
    final isFavourite = ref.watch(favouritesProvider).contains(saved);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text('${champion.name}: compare'),
        actions: [
          IconButton(
            tooltip: isFavourite ? 'Remove from favourites' : 'Save to favourites',
            icon: Icon(isFavourite ? Icons.star : Icons.star_outline),
            onPressed: () =>
                ref.read(favouritesProvider.notifier).toggle(saved),
          ),
        ],
      ),
      body: PageFrame(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              enemies.isEmpty
                  ? 'No enemy team entered: showing general notes only.'
                  : 'Against: ${enemies.map((c) => c.name).join(', ')}',
              style: theme.textTheme.bodyMedium,
            ),
            DataLabel(label: repository.dataLabel),
            const SizedBox(height: 8),
            _StatsTable(rows: comparisonRows(a, b), a: a.name, b: b.name),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _ItemCard(item: a, profile: profile)),
                const SizedBox(width: 8),
                Expanded(child: _ItemCard(item: b, profile: profile)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatsTable extends StatelessWidget {
  const _StatsTable({required this.rows, required this.a, required this.b});

  final List<ComparisonRow> rows;
  final String a;
  final String b;

  @override
  Widget build(BuildContext context) {
    final bold = Theme.of(context).textTheme.titleSmall;
    Widget line(String label, String x, String y, {TextStyle? style}) =>
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              Expanded(child: Text(label, style: style)),
              Expanded(child: Text(x, style: style)),
              Expanded(child: Text(y, style: style)),
            ],
          ),
        );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            line('', a, b, style: bold),
            const Divider(),
            for (final row in rows) line(row.label, row.a, row.b),
          ],
        ),
      ),
    );
  }
}

class _ItemCard extends StatelessWidget {
  const _ItemCard({required this.item, required this.profile});

  final Item item;
  final EnemyProfile profile;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final notes = matchupNotes(item, profile);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(item.name, style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            Text(item.summary),
            const SizedBox(height: 8),
            Text('+ ${item.strength}'),
            const SizedBox(height: 4),
            Text('− ${item.weakness}'),
            if (notes.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('This game', style: theme.textTheme.labelLarge),
              for (final note in notes)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    '• $note',
                    style: TextStyle(color: theme.colorScheme.primary),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
