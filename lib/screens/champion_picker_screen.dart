import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../models/game_data.dart';
import '../state/providers.dart';
import '../widgets/game_data_gate.dart';
import '../widgets/live_game_dialog.dart';
import '../widgets/page_frame.dart';

/// The start screen: choose the champion you play.
class ChampionPickerScreen extends ConsumerStatefulWidget {
  const ChampionPickerScreen({super.key});

  @override
  ConsumerState<ChampionPickerScreen> createState() =>
      _ChampionPickerScreenState();
}

class _ChampionPickerScreenState extends ConsumerState<ChampionPickerScreen> {
  // Local UI state: only this screen needs the search text and the filter.
  String _query = '';
  ChampionClass? _class;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('BuildCheck'),
        actions: [
          IconButton(
            tooltip: 'Refresh game data',
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.read(gameDataProvider.notifier).refresh(),
          ),
          IconButton(
            tooltip: 'Favourites',
            icon: const Icon(Icons.star_outline),
            onPressed: () => context.go('/favourites'),
          ),
          IconButton(
            tooltip: 'Account',
            icon: const Icon(Icons.account_circle_outlined),
            onPressed: () => context.go('/account'),
          ),
          IconButton(
            tooltip: 'About',
            icon: const Icon(Icons.info_outline),
            onPressed: () => context.go('/about'),
          ),
        ],
      ),
      body: GameDataGate(builder: _content),
    );
  }

  Widget _content(BuildContext context, GameData data) {
    final q = _query.trim().toLowerCase();
    final champions = [
      for (final c in data.champions)
        if ((q.isEmpty || c.name.toLowerCase().contains(q)) &&
            (_class == null || c.classes.contains(_class)))
          c,
    ];

    return PageFrame(
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            sliver: SliverList.list(
              children: [
                FilledButton.tonalIcon(
                  onPressed: () => showLiveGameImport(context, data),
                  icon: const Icon(Icons.sports_esports),
                  label: const Text('Read teams from my game'),
                ),
                const SizedBox(height: 16),
                Text(
                  'Or choose the champion you play:',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                TextField(
                  decoration: const InputDecoration(
                    labelText: 'Search champions',
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (value) => setState(() => _query = value),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('All'),
                      selected: _class == null,
                      onSelected: (_) => setState(() => _class = null),
                    ),
                    for (final c in ChampionClass.values)
                      ChoiceChip(
                        label: Text(c.label),
                        selected: _class == c,
                        onSelected: (_) => setState(() => _class = c),
                      ),
                  ],
                ),
                DataLabel(label: data.label),
                if (champions.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'No champion matches your search.',
                      textAlign: TextAlign.center,
                    ),
                  ),
              ],
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            sliver: SliverList.builder(
              itemCount: champions.length,
              itemBuilder: (context, i) {
                final c = champions[i];
                return Card(
                  child: ListTile(
                    leading: GameIcon(url: c.imageUrl),
                    title: Text(c.name),
                    subtitle: Text(
                      '${c.classes.map((x) => x.label).join(', ')} · '
                      '${c.damageType.label} damage',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.go('/champion/${c.id}'),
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
