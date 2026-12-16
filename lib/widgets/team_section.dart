import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../models/game_data.dart';
import '../state/providers.dart';
import 'page_frame.dart';

/// Which team a section edits.
enum TeamSide {
  allies('Your team', 'Add teammate'),
  enemies('Enemy team', 'Add enemy');

  const TeamSide(this.title, this.addLabel);

  final String title;
  final String addLabel;

  NotifierProvider<TeamNotifier, List<String>> get provider =>
      this == allies ? allyTeamProvider : enemyTeamProvider;
}

/// A team as chips, with a button that opens the champion picker.
class TeamSection extends ConsumerWidget {
  const TeamSection({
    super.key,
    required this.side,
    required this.champions,
    required this.ownChampionId,
  });

  final TeamSide side;
  final List<Champion> champions;
  final String ownChampionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ids = ref.watch(side.provider);
    final team = ref.read(side.provider.notifier);
    // A champion can only be in one team, and not be you.
    final taken = {
      ownChampionId,
      ...ref.watch(allyTeamProvider),
      ...ref.watch(enemyTeamProvider),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '${side.title} (${ids.length}/${team.maxSize})',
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
            if (ids.length < team.maxSize)
              ActionChip(
                avatar: const Icon(Icons.add),
                label: Text(side.addLabel),
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => TeamPickerSheet(
                    side: side,
                    champions: [
                      for (final c in champions)
                        if (!taken.contains(c.id) || ids.contains(c.id)) c,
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

/// A searchable list of champions to add to or remove from one team.
class TeamPickerSheet extends ConsumerStatefulWidget {
  const TeamPickerSheet({super.key, required this.side, required this.champions});

  final TeamSide side;
  final List<Champion> champions;

  @override
  ConsumerState<TeamPickerSheet> createState() => _TeamPickerSheetState();
}

class _TeamPickerSheetState extends ConsumerState<TeamPickerSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final provider = widget.side.provider;
    final ids = ref.watch(provider);
    final max = ref.read(provider.notifier).maxSize;
    final full = ids.length >= max;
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
                      '${widget.side.title} (${ids.length}/$max)',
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
                  labelText: 'Search champions',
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
                        ? (_) => ref.read(provider.notifier).toggle(c.id)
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
