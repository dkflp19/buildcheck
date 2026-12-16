import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../models/game_data.dart';
import '../state/providers.dart';
import 'page_frame.dart';

/// The enemy team as chips, with a button that opens the champion picker.
class EnemyTeamSection extends ConsumerWidget {
  const EnemyTeamSection({
    super.key,
    required this.champions,
    required this.ownChampionId,
  });

  final List<Champion> champions;
  final String ownChampionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ids = ref.watch(enemyTeamProvider);
    final team = ref.read(enemyTeamProvider.notifier);
    final full = ids.length >= EnemyTeamNotifier.maxEnemies;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Enemy team (${ids.length}/${EnemyTeamNotifier.maxEnemies})',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            if (ids.isNotEmpty)
              TextButton(onPressed: team.clear, child: const Text('Clear')),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final id in ids)
              if (findChampion(champions, id) case final c?)
                InputChip(
                  avatar: GameIcon(url: c.imageUrl, size: 24),
                  label: Text(c.name),
                  onDeleted: () => team.toggle(c.id),
                ),
            if (!full)
              ActionChip(
                avatar: const Icon(Icons.add),
                label: const Text('Add enemy'),
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => EnemyPickerSheet(
                    champions: [
                      for (final c in champions)
                        if (c.id != ownChampionId) c,
                    ],
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// A searchable list of champions to add to or remove from the enemy team.
class EnemyPickerSheet extends ConsumerStatefulWidget {
  const EnemyPickerSheet({super.key, required this.champions});

  final List<Champion> champions;

  @override
  ConsumerState<EnemyPickerSheet> createState() => _EnemyPickerSheetState();
}

class _EnemyPickerSheetState extends ConsumerState<EnemyPickerSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final ids = ref.watch(enemyTeamProvider);
    final full = ids.length >= EnemyTeamNotifier.maxEnemies;
    final q = _query.trim().toLowerCase();
    final shown = [
      for (final c in widget.champions)
        if (q.isEmpty || c.name.toLowerCase().contains(q)) c,
    ];

    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.8,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Enemy team (${ids.length}/${EnemyTeamNotifier.maxEnemies})',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Done'),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Search enemy champions',
                  prefixIcon: Icon(Icons.search),
                  border: OutlineInputBorder(),
                ),
                onChanged: (value) => setState(() => _query = value),
              ),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: shown.length,
                itemBuilder: (context, i) {
                  final c = shown[i];
                  final picked = ids.contains(c.id);
                  return CheckboxListTile(
                    value: picked,
                    onChanged: picked || !full
                        ? (_) => ref.read(enemyTeamProvider.notifier).toggle(c.id)
                        : null,
                    secondary: GameIcon(url: c.imageUrl, size: 32),
                    title: Text(c.name),
                    subtitle: Text('${c.damageType.label} damage'),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
