import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../models/game_data.dart';
import '../models/matchup.dart';
import '../state/providers.dart';
import '../widgets/page_frame.dart';
import 'not_found_screen.dart';

/// For one champion: enter the enemy team, then pick two items to compare.
class OptionsScreen extends ConsumerStatefulWidget {
  const OptionsScreen({super.key, required this.championId});

  final String championId;

  @override
  ConsumerState<OptionsScreen> createState() => _OptionsScreenState();
}

class _OptionsScreenState extends ConsumerState<OptionsScreen> {
  // The two items picked for comparison. Local: only this screen needs them.
  final List<String> _picked = [];

  void _togglePick(String itemId) {
    setState(() {
      if (_picked.contains(itemId)) {
        _picked.remove(itemId);
      } else if (_picked.length < 2) {
        _picked.add(itemId);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final repository = ref.watch(gameDataRepositoryProvider);
    final allChampions = repository.champions();
    final champion = findChampion(allChampions, widget.championId);
    if (champion == null) return const NotFoundScreen();

    final enemyIds = ref.watch(enemyTeamProvider);
    final enemies = [
      for (final id in enemyIds) ?findChampion(allChampions, id),
    ];
    final profile = EnemyProfile.of(enemies);
    final items = repository
        .items()
        .where((item) => item.suits(champion.damageType))
        .toList();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(champion.name)),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: FilledButton.icon(
            onPressed: _picked.length == 2
                ? () => context.go(
                    '/champion/${champion.id}/compare/${_picked[0]}/${_picked[1]}',
                  )
                : null,
            icon: const Icon(Icons.compare_arrows),
            label: Text(
              _picked.length == 2
                  ? 'Compare'
                  : 'Pick ${2 - _picked.length} more to compare',
            ),
          ),
        ),
      ),
      body: PageFrame(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Enemy team (${enemyIds.length}/${EnemyTeamNotifier.maxEnemies})',
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                if (enemyIds.isNotEmpty)
                  TextButton(
                    onPressed: () =>
                        ref.read(enemyTeamProvider.notifier).clear(),
                    child: const Text('Clear'),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final c in allChampions)
                  if (c.id != champion.id)
                    FilterChip(
                      label: Text(c.name),
                      selected: enemyIds.contains(c.id),
                      onSelected: (_) =>
                          ref.read(enemyTeamProvider.notifier).toggle(c.id),
                    ),
              ],
            ),
            DataLabel(label: repository.dataLabel),
            const SizedBox(height: 8),
            Text('Items', style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              'Pick two items to compare them side by side.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            for (final item in items)
              Card(
                child: CheckboxListTile(
                  value: _picked.contains(item.id),
                  // Disabled once two others are picked.
                  onChanged:
                      _picked.contains(item.id) || _picked.length < 2
                      ? (_) => _togglePick(item.id)
                      : null,
                  title: Text('${item.name} · ${item.cost} g'),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.summary),
                      for (final note in matchupNotes(item, profile))
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            '• $note',
                            style: TextStyle(color: theme.colorScheme.primary),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
