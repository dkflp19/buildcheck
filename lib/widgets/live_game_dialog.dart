import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../data/backend.dart';
import '../models/game_data.dart';
import '../models/live_game.dart';
import '../state/providers.dart';

/// Opens the dialog that reads both teams from the player's running game,
/// fills in the teams and opens the player's champion.
Future<void> showLiveGameImport(BuildContext context, GameData data) async {
  final championId = await showDialog<String>(
    context: context,
    builder: (_) => LiveGameDialog(data: data),
  );
  if (championId != null && context.mounted) {
    context.go('/champion/$championId');
  }
}

class LiveGameDialog extends ConsumerStatefulWidget {
  const LiveGameDialog({super.key, required this.data});

  final GameData data;

  @override
  ConsumerState<LiveGameDialog> createState() => _LiveGameDialogState();
}

class _LiveGameDialogState extends ConsumerState<LiveGameDialog> {
  final _formKey = GlobalKey<FormState>();
  final _riotId = TextEditingController();
  String _platform = 'eun1';
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _riotId.dispose();
    super.dispose();
  }

  Future<void> _read() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final game = await ref
          .read(liveGameRepositoryProvider)
          .lookUp(RiotId.tryParse(_riotId.text)!, _platform);
      final champions = widget.data.champions;
      List<String> ids(List<int> keys) => [
        for (final k in keys) ?findChampionByKey(champions, k)?.id,
      ];
      final me = findChampionByKey(champions, game.championKey);
      if (me == null) {
        throw const BackendException(
          'Your champion is not in this patch\'s data yet. Refresh the game data.',
        );
      }
      ref.read(allyTeamProvider.notifier).set(ids(game.allyKeys));
      ref.read(enemyTeamProvider.notifier).set(ids(game.enemyKeys));
      if (mounted) Navigator.of(context).pop(me.id);
    } on BackendException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Read teams from my game'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Works once your game has loaded, not during champion select. '
                'Your Riot ID is used only for this lookup and is not saved.',
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _riotId,
                decoration: const InputDecoration(
                  labelText: 'Riot ID',
                  hintText: 'Name#TAG',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => RiotId.tryParse(v ?? '') == null
                    ? 'Enter your Riot ID as Name#TAG.'
                    : null,
                onFieldSubmitted: (_) => _read(),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _platform,
                // Long server names shorten with '…' instead of overflowing.
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Server',
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final e in riotPlatforms.entries)
                    DropdownMenuItem(
                      value: e.key,
                      child: Text(e.value, overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (v) => setState(() => _platform = v ?? _platform),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _busy ? null : _read,
          child: _busy
              ? const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Read teams'),
        ),
      ],
    );
  }
}
