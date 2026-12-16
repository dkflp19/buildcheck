import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../models/game_data.dart';
import '../models/matchup.dart';
import '../models/saved_comparison.dart';
import '../state/providers.dart';
import '../widgets/game_data_gate.dart';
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
    final data = ref.watch(gameDataProvider).value;
    if (data != null &&
        (findChampion(data.champions, championId) == null ||
            findItem(data.items, itemA) == null ||
            findItem(data.items, itemB) == null)) {
      return const NotFoundScreen();
    }
    final champion = data == null ? null : findChampion(data.champions, championId);
    final saved = SavedComparison(
      championId: championId,
      itemA: itemA,
      itemB: itemB,
    );
    final isFavourite = ref.watch(favouritesProvider).contains(saved);

    return Scaffold(
      appBar: AppBar(
        title: Text('${champion?.name ?? 'Champion'}: compare'),
        actions: [
          IconButton(
            tooltip: isFavourite ? 'Remove from favourites' : 'Save to favourites',
            icon: Icon(isFavourite ? Icons.star : Icons.star_outline),
            onPressed: () => ref.read(favouritesProvider.notifier).toggle(saved),
          ),
        ],
      ),
      body: GameDataGate(
        builder: (context, data) => _content(context, ref, data),
      ),
    );
  }

  Widget _content(BuildContext context, WidgetRef ref, GameData data) {
    final a = findItem(data.items, itemA)!;
    final b = findItem(data.items, itemB)!;
    final enemies = [
      for (final id in ref.watch(enemyTeamProvider))
        ?findChampion(data.champions, id),
    ];
    final profile = EnemyProfile.of(enemies);

    return PageFrame(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  enemies.isEmpty
                      ? 'No enemy team entered: general notes only.'
                      : 'Against: ${enemies.map((c) => c.name).join(', ')}',
                ),
              ),
              TextButton(
                onPressed: () => context.go('/champion/$championId'),
                child: const Text('Edit team'),
              ),
            ],
          ),
          DataLabel(label: data.label),
          const SizedBox(height: 8),
          _StatsTable(rows: comparisonRows(a, b), a: a, b: b),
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
    );
  }
}

class _StatsTable extends StatelessWidget {
  const _StatsTable({required this.rows, required this.a, required this.b});

  final List<ComparisonRow> rows;
  final Item a;
  final Item b;

  @override
  Widget build(BuildContext context) {
    final bold = Theme.of(context).textTheme.titleSmall;
    Widget line(Widget label, Widget x, Widget y) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: label),
          const SizedBox(width: 8),
          Expanded(child: x),
          const SizedBox(width: 8),
          Expanded(child: y),
        ],
      ),
    );
    Widget head(Item item) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GameIcon(url: item.imageUrl, size: 32),
        const SizedBox(height: 4),
        Text(item.name, style: bold),
      ],
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            line(const SizedBox.shrink(), head(a), head(b)),
            const Divider(),
            for (final row in rows)
              line(Text(row.label), Text(row.a), Text(row.b)),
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
            if (item.plaintext.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(item.plaintext),
            ],
            if (item.tags.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Gives: ${item.tags.map((t) => t.label).join(', ')}',
                style: theme.textTheme.bodySmall,
              ),
            ],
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
