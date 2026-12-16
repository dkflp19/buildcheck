import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../models/game_data.dart';
import '../state/providers.dart';
import '../widgets/game_data_gate.dart';
import '../widgets/page_frame.dart';
import 'not_found_screen.dart';

/// Pick two runes from Riot's rune trees and read them side by side.
class RunesScreen extends ConsumerStatefulWidget {
  const RunesScreen({super.key, required this.championId});

  final String championId;

  @override
  ConsumerState<RunesScreen> createState() => _RunesScreenState();
}

class _RunesScreenState extends ConsumerState<RunesScreen> {
  // Local UI state: the open tree and the two picked runes.
  int _tree = 0;
  final List<String> _picked = [];

  void _toggle(String id) {
    setState(() {
      if (_picked.contains(id)) {
        _picked.remove(id);
      } else if (_picked.length < 2) {
        _picked.add(id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(gameDataProvider).value;
    final champion = data == null ? null : findChampion(data.champions, widget.championId);
    if (data != null && champion == null) return const NotFoundScreen();

    return Scaffold(
      appBar: AppBar(title: Text('${champion?.name ?? 'Champion'}: runes')),
      body: GameDataGate(builder: _content),
    );
  }

  Widget _content(BuildContext context, GameData data) {
    final theme = Theme.of(context);
    if (data.runeTrees.isEmpty) {
      return const Center(child: Text('No rune data for this patch.'));
    }
    final tree = data.runeTrees[_tree.clamp(0, data.runeTrees.length - 1)];
    final picked = [for (final id in _picked) ?findRune(data.runes, id)];

    return PageFrame(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Pick two runes to compare. You can pick from different trees.',
            style: theme.textTheme.bodySmall,
          ),
          DataLabel(label: data.label),
          if (picked.length == 2) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _RuneCard(rune: picked[0])),
                const SizedBox(width: 8),
                Expanded(child: _RuneCard(rune: picked[1])),
              ],
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => setState(_picked.clear),
                child: const Text('Clear'),
              ),
            ),
          ],
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < data.runeTrees.length; i++)
                ChoiceChip(
                  avatar: GameIcon(url: data.runeTrees[i].iconUrl, size: 20),
                  label: Text(data.runeTrees[i].name),
                  selected: i == _tree,
                  onSelected: (_) => setState(() => _tree = i),
                ),
            ],
          ),
          for (var s = 0; s < tree.slots.length; s++) ...[
            const SizedBox(height: 12),
            Text(
              s == 0 ? 'Keystones' : 'Row $s',
              style: theme.textTheme.titleSmall,
            ),
            for (final rune in tree.slots[s])
              CheckboxListTile(
                value: _picked.contains(rune.id),
                onChanged: _picked.contains(rune.id) || _picked.length < 2
                    ? (_) => _toggle(rune.id)
                    : null,
                secondary: GameIcon(url: rune.iconUrl, size: 32),
                title: Text(rune.name),
                subtitle: Text(
                  rune.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _RuneCard extends StatelessWidget {
  const _RuneCard({required this.rune});

  final Rune rune;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GameIcon(url: rune.iconUrl, size: 40),
            const SizedBox(height: 8),
            Text(rune.name, style: theme.textTheme.titleSmall),
            Text(
              '${rune.treeName} · ${rune.slot == 0 ? 'Keystone' : 'Row ${rune.slot}'}',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            Text(rune.description),
          ],
        ),
      ),
    );
  }
}
