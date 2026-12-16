import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../models/game_data.dart';
import '../models/matchup.dart';
import '../models/win_stats.dart';
import '../state/providers.dart';
import '../widgets/team_section.dart';
import '../widgets/game_data_gate.dart';
import '../widgets/live_game_dialog.dart';
import '../widgets/page_frame.dart';
import 'not_found_screen.dart';

enum _ItemFilter { all, damage, defence, antiHeal }

/// For one champion: enter the enemy team, then pick two items to compare.
class OptionsScreen extends ConsumerStatefulWidget {
  const OptionsScreen({super.key, required this.championId});

  final String championId;

  @override
  ConsumerState<OptionsScreen> createState() => _OptionsScreenState();
}

class _OptionsScreenState extends ConsumerState<OptionsScreen> {
  // Local UI state: the two picked items, the search and the filter.
  final List<String> _picked = [];
  String _query = '';
  _ItemFilter _filter = _ItemFilter.all;
  bool _byWinRate = false;

  void _togglePick(String itemId) {
    setState(() {
      if (_picked.contains(itemId)) {
        _picked.remove(itemId);
      } else if (_picked.length < 2) {
        _picked.add(itemId);
      }
    });
  }

  bool _matchesFilter(Item item) {
    final t = item.tags;
    return switch (_filter) {
      _ItemFilter.all => true,
      _ItemFilter.damage =>
        t.contains(ItemTag.attackDamage) ||
            t.contains(ItemTag.abilityPower) ||
            t.contains(ItemTag.attackSpeed) ||
            t.contains(ItemTag.lethality),
      _ItemFilter.defence =>
        t.contains(ItemTag.health) ||
            t.contains(ItemTag.armor) ||
            t.contains(ItemTag.magicResist),
      _ItemFilter.antiHeal => t.contains(ItemTag.antiHeal),
    };
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(gameDataProvider).value;
    final champion = data == null
        ? null
        : findChampion(data.champions, widget.championId);
    if (data != null && champion == null) return const NotFoundScreen();

    return Scaffold(
      appBar: AppBar(title: Text(champion?.name ?? 'Champion')),
      bottomNavigationBar: champion == null
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: FilledButton.icon(
                  onPressed: _picked.length == 2
                      ? () => context.go(
                          '/champion/${champion.id}/compare/'
                          '${_picked[0]}/${_picked[1]}',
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
      body: GameDataGate(
        builder: (context, data) => _content(context, data, champion!),
      ),
    );
  }

  Widget _content(BuildContext context, GameData data, Champion champion) {
    final theme = Theme.of(context);
    final enemies = [
      for (final id in ref.watch(enemyTeamProvider))
        ?findChampion(data.champions, id),
    ];
    final profile = EnemyProfile.of(enemies);
    final q = _query.trim().toLowerCase();
    // Win rates from real games; the list works without them too.
    final rates = ref
        .watch(itemWinRatesProvider(
          (version: data.version, championKey: champion.key, opponentKey: null),
        ))
        .value;
    final items = [
      for (final item in data.items)
        if (item.suits(champion.damageType) &&
            _matchesFilter(item) &&
            (q.isEmpty || item.name.toLowerCase().contains(q)))
          item,
    ];
    if (_byWinRate && rates != null) {
      // Items with enough games first, highest win rate first.
      double key(Item i) {
        final s = rates.of(i.id);
        return s.enough ? s.rate : -1;
      }
      items.sort((x, y) => key(y).compareTo(key(x)));
    }

    return PageFrame(
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            sliver: SliverList.list(
              children: [
                Row(
                  children: [
                    GameIcon(url: champion.imageUrl, size: 56),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(champion.title, style: theme.textTheme.bodyMedium),
                          Text(
                            '${champion.classes.map((c) => c.label).join(', ')}'
                            ' · ${champion.damageType.label} damage',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => showLiveGameImport(context, data),
                      icon: const Icon(Icons.sports_esports),
                      label: const Text('Read teams from my game'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () =>
                          context.go('/champion/${champion.id}/runes'),
                      icon: const Icon(Icons.auto_awesome),
                      label: const Text('Compare runes'),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TeamSection(
                  side: TeamSide.enemies,
                  champions: data.champions,
                  ownChampionId: champion.id,
                ),
                const SizedBox(height: 12),
                TeamSection(
                  side: TeamSide.allies,
                  champions: data.champions,
                  ownChampionId: champion.id,
                ),
                DataLabel(label: data.label),
                Text('Items', style: theme.textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(
                  'Pick two items to compare them side by side.',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 8),
                TextField(
                  decoration: const InputDecoration(
                    labelText: 'Search items',
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (value) => setState(() => _query = value),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final (filter, label) in const [
                      (_ItemFilter.all, 'All'),
                      (_ItemFilter.damage, 'Damage'),
                      (_ItemFilter.defence, 'Defence'),
                      (_ItemFilter.antiHeal, 'Anti-heal'),
                    ])
                      ChoiceChip(
                        label: Text(label),
                        selected: _filter == filter,
                        onSelected: (_) => setState(() => _filter = filter),
                      ),
                    FilterChip(
                      avatar: const Icon(Icons.query_stats),
                      label: const Text('Highest win rate first'),
                      selected: _byWinRate,
                      onSelected: (v) => setState(() => _byWinRate = v),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (items.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'No item matches your search.',
                      textAlign: TextAlign.center,
                    ),
                  ),
              ],
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            sliver: SliverList.builder(
              itemCount: items.length,
              itemBuilder: (context, i) {
                final item = items[i];
                final notes = matchupNotes(item, profile);
                final picked = _picked.contains(item.id);
                return Card(
                  child: CheckboxListTile(
                    value: picked,
                    // Disabled once two others are picked.
                    onChanged: picked || _picked.length < 2
                        ? (_) => _togglePick(item.id)
                        : null,
                    secondary: GameIcon(url: item.imageUrl),
                    title: Text('${item.name} · ${item.cost} g'),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (item.plaintext.isNotEmpty) Text(item.plaintext),
                        if (rates != null && rates.of(item.id).enough)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              'Win rate ${formatRate(rates.of(item.id).rate)}'
                              ' · ${rates.of(item.id).games} games',
                              style: theme.textTheme.labelMedium,
                            ),
                          ),
                        for (final note in notes)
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
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
