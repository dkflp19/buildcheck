import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../models/game_data.dart';
import '../state/providers.dart';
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
  Role? _role;

  @override
  Widget build(BuildContext context) {
    final repository = ref.watch(gameDataRepositoryProvider);
    final q = _query.trim().toLowerCase();
    final champions = repository
        .champions()
        .where((c) => q.isEmpty || c.name.toLowerCase().contains(q))
        .where((c) => _role == null || c.roles.contains(_role))
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('BuildCheck'),
        actions: [
          IconButton(
            tooltip: 'Favourites',
            icon: const Icon(Icons.star_outline),
            onPressed: () => context.go('/favourites'),
          ),
          IconButton(
            tooltip: 'About',
            icon: const Icon(Icons.info_outline),
            onPressed: () => context.go('/about'),
          ),
        ],
      ),
      body: PageFrame(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Which champion do you play?',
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
                  label: const Text('All roles'),
                  selected: _role == null,
                  onSelected: (_) => setState(() => _role = null),
                ),
                for (final role in Role.values)
                  ChoiceChip(
                    label: Text(role.label),
                    selected: _role == role,
                    onSelected: (_) => setState(() => _role = role),
                  ),
              ],
            ),
            DataLabel(label: repository.dataLabel),
            if (champions.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'No champion matches your search.',
                  textAlign: TextAlign.center,
                ),
              ),
            for (final champion in champions)
              Card(
                child: ListTile(
                  title: Text(champion.name),
                  subtitle: Text(
                    '${champion.roles.map((r) => r.label).join(', ')} · '
                    '${champion.damageType.label} damage',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.go('/champion/${champion.id}'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
