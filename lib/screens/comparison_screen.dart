import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../data/backend.dart';
import '../models/evaluation.dart';
import '../models/game_data.dart';
import '../models/matchup.dart';
import '../models/saved_comparison.dart';
import '../state/providers.dart';
import '../widgets/game_data_gate.dart';
import '../widgets/page_frame.dart';
import '../widgets/win_rate_card.dart';
import 'not_found_screen.dart';

/// Two items evaluated for one champion, its team and the enemy team.
///
/// It scores each item, says which fits this game better and why, and shows
/// the stats side by side. The player decides.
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
    final champion = data == null
        ? null
        : findChampion(data.champions, championId);
    final saved = SavedComparison(
      championId: championId,
      itemA: itemA,
      itemB: itemB,
    );
    final favourites = ref.watch(favouritesProvider);
    final isFavourite = favourites.value?.contains(saved) ?? false;

    Future<void> toggleFavourite() async {
      try {
        await ref.read(favouritesProvider.notifier).toggle(saved);
      } on BackendException catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(e.message)),
          );
        }
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('${champion?.name ?? 'Champion'}: compare'),
        actions: [
          IconButton(
            tooltip: isFavourite
                ? 'Remove from favourites'
                : 'Save to favourites',
            icon: Icon(isFavourite ? Icons.star : Icons.star_outline),
            // Disabled until the saved list has loaded.
            onPressed: favourites.hasValue ? toggleFavourite : null,
          ),
        ],
      ),
      body: GameDataGate(
        builder: (context, data) => _content(context, ref, data),
      ),
    );
  }

  Widget _content(BuildContext context, WidgetRef ref, GameData data) {
    final theme = Theme.of(context);
    final champion = findChampion(data.champions, championId)!;
    final a = findItem(data.items, itemA)!;
    final b = findItem(data.items, itemB)!;
    List<Champion> lookUp(List<String> ids) => [
      for (final id in ids) ?findChampion(data.champions, id),
    ];
    final enemies = lookUp(ref.watch(enemyTeamProvider));
    final allies = lookUp(ref.watch(allyTeamProvider));
    final comparison = compareItems(
      a,
      b,
      GameContext(
        champion: champion,
        allies: allies,
        enemies: enemies,
        statGold: data.statGold,
      ),
    );
    final winner = comparison.better;

    return PageFrame(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  [
                    enemies.isEmpty
                        ? 'No enemy team entered'
                        : 'Against: ${enemies.map((c) => c.name).join(', ')}',
                    if (allies.isNotEmpty)
                      'With: ${allies.map((c) => c.name).join(', ')}',
                  ].join('\n'),
                ),
              ),
              TextButton(
                onPressed: () => context.go('/champion/$championId'),
                child: const Text('Edit teams'),
              ),
            ],
          ),
          DataLabel(label: data.label),
          Card(
            color: theme.colorScheme.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        winner == null ? Icons.balance : Icons.check_circle,
                        color: theme.colorScheme.onPrimaryContainer,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'BuildCheck verdict',
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(comparison.verdict),
                  if (enemies.isEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Add the enemy team for a verdict that fits your game.',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          WinRateCard(
            version: data.version,
            champion: champion,
            a: a,
            b: b,
            enemies: enemies,
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _ScoreCard(
                  evaluation: comparison.a,
                  highlighted: identical(winner, comparison.a),
                  enemies: EnemyProfile.of(enemies),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _ScoreCard(
                  evaluation: comparison.b,
                  highlighted: identical(winner, comparison.b),
                  enemies: EnemyProfile.of(enemies),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _StatsTable(comparison: comparison),
          const SizedBox(height: 8),
          Text(
            'The points are a rule-based estimate from each item\'s real stats, '
            'its price compared with basic items, and the champions in both '
            'teams. It is not based on match results.',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _ScoreCard extends StatelessWidget {
  const _ScoreCard({
    required this.evaluation,
    required this.highlighted,
    required this.enemies,
  });

  final ItemEvaluation evaluation;
  final bool highlighted;
  final EnemyProfile enemies;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final item = evaluation.item;
    final notes = matchupNotes(item, enemies);
    return Card(
      shape: highlighted
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: theme.colorScheme.primary, width: 2),
            )
          : null,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                GameIcon(url: item.imageUrl, size: 36),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(item.name, style: theme.textTheme.titleSmall),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Semantics(
              // Its own node, so a screen reader reads it as one sentence.
              container: true,
              label: '${item.name}: ${evaluation.score.round()} of 100 points',
              excludeSemantics: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${evaluation.score.round()} points',
                    style: theme.textTheme.headlineSmall,
                  ),
                  LinearProgressIndicator(value: evaluation.score / 100),
                ],
              ),
            ),
            const SizedBox(height: 8),
            for (final f in evaluation.factors)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${f.name}: ${f.points >= 0 ? '+' : ''}${f.points.round()}',
                      style: theme.textTheme.labelLarge,
                    ),
                    Text(f.explanation, style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
            if (evaluation.factors.isEmpty)
              Text(
                'Nothing in this game makes this item stand out.',
                style: theme.textTheme.bodySmall,
              ),
            if (notes.isNotEmpty) ...[
              const SizedBox(height: 8),
              for (final note in notes)
                Text(
                  '• $note',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StatsTable extends StatelessWidget {
  const _StatsTable({required this.comparison});

  final ItemComparison comparison;

  @override
  Widget build(BuildContext context) {
    final a = comparison.a;
    final b = comparison.b;
    final bold = Theme.of(context).textTheme.titleSmall;
    String pct(double x) => '${(x * 100).round()} %';
    Widget line(String label, String x, String y, {TextStyle? style}) =>
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: Text(label, style: style)),
              const SizedBox(width: 8),
              Expanded(child: Text(x, style: style)),
              const SizedBox(width: 8),
              Expanded(child: Text(y, style: style)),
            ],
          ),
        );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            line('Stats', a.item.name, b.item.name, style: bold),
            const Divider(),
            for (final row in comparisonRows(a.item, b.item))
              line(row.label, row.a, row.b),
            const Divider(),
            line('Stats worth', '${a.statValue.round()} g', '${b.statValue.round()} g'),
            line('Gold efficiency', pct(a.goldEfficiency), pct(b.goldEfficiency)),
            line(
              'Effective health vs this team',
              '+${pct(a.effectiveHealthGain)}',
              '+${pct(b.effectiveHealthGain)}',
            ),
          ],
        ),
      ),
    );
  }
}
