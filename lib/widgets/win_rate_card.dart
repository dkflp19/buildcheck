import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../models/game_data.dart';
import '../models/win_stats.dart';
import '../state/providers.dart';
import 'game_data_gate.dart';

/// Real win rates of two items for a champion, and whether the gap between
/// them is larger than chance. Also per lane opponent, when there is data.
class WinRateCard extends ConsumerWidget {
  const WinRateCard({
    super.key,
    required this.version,
    required this.champion,
    required this.a,
    required this.b,
    required this.enemies,
  });

  final String version;
  final Champion champion;
  final Item a;
  final Item b;
  final List<Champion> enemies;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final rates = ref.watch(itemWinRatesProvider(
      (version: version, championKey: champion.key, opponentKey: null),
    ));

    final List<Widget> body = switch (rates) {
      AsyncData(:final value) => _content(context, ref, value),
      AsyncError(:final error) => [
        Text('Could not load win rates. ${describeFailure(error)}'),
        const SizedBox(height: 8),
        TextButton(
          onPressed: () => ref.invalidate(itemWinRatesProvider),
          child: const Text('Try again'),
        ),
      ],
      _ => [
        const Text('Loading win rates from real games…'),
        const SizedBox(height: 8),
        const LinearProgressIndicator(),
      ],
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.query_stats),
                const SizedBox(width: 8),
                Expanded(
                  child: Text('From real games', style: theme.textTheme.titleMedium),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ...body,
          ],
        ),
      ),
    );
  }

  List<Widget> _content(BuildContext context, WidgetRef ref, ItemWinRates rates) {
    final theme = Theme.of(context);
    final sa = rates.of(a.id);
    final sb = rates.of(b.id);
    final verdict = compareWinRates(sa, sb);
    final higher = sa.rate >= sb.rate ? a : b;
    final hi = higher == a ? sa : sb;
    final lo = higher == a ? sb : sa;

    final summary = switch (verdict) {
      WinRateVerdict.notEnoughData =>
        'Not enough real games yet for a fair comparison '
            '(${sa.games} and ${sb.games} games; at least ${WinStat.minGames} '
            'each are needed). The collector adds games every few minutes.',
      WinRateVerdict.withinChance =>
        'The gap (${formatRate(hi.rate)} vs ${formatRate(lo.rate)}) is within '
            'chance: in real games both win about equally often.',
      WinRateVerdict.clearDifference =>
        'In real games, ${champion.name} won clearly more often with '
            '${higher.name} (${formatRate(hi.rate)} vs ${formatRate(lo.rate)}).',
    };

    Widget line(Item item, WinStat s) {
      final i = s.interval;
      return Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Text(
          s.enough
              ? '${item.name}: ${formatRate(s.rate)} in ${s.games} games '
                    '(likely ${formatRate(i.low)}–${formatRate(i.high)})'
              : '${item.name}: ${s.games} games, too few to show',
        ),
      );
    }

    return [
      Text(summary, style: theme.textTheme.bodyLarge),
      const SizedBox(height: 8),
      line(a, sa),
      line(b, sb),
      for (final enemy in enemies)
        _MatchupLine(
          version: version,
          champion: champion,
          enemy: enemy,
          a: a,
          b: b,
        ),
      const SizedBox(height: 12),
      Text(
        'Ranked solo games of high-elo players, ${rates.patchLabel}. A win rate '
        'shows how often games with the item were won, not that the item '
        'caused the win.',
        style: theme.textTheme.bodySmall,
      ),
    ];
  }
}

/// "Against Ahri in lane: …", shown only when one of the items has enough
/// games against that opponent.
class _MatchupLine extends ConsumerWidget {
  const _MatchupLine({
    required this.version,
    required this.champion,
    required this.enemy,
    required this.a,
    required this.b,
  });

  final String version;
  final Champion champion;
  final Champion enemy;
  final Item a;
  final Item b;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rates = ref
        .watch(itemWinRatesProvider(
          (version: version, championKey: champion.key, opponentKey: enemy.key),
        ))
        .value;
    if (rates == null) return const SizedBox.shrink();
    final sa = rates.of(a.id);
    final sb = rates.of(b.id);
    if (!sa.enough && !sb.enough) return const SizedBox.shrink();
    String part(Item item, WinStat s) => s.enough
        ? '${item.name} ${formatRate(s.rate)} (${s.games})'
        : '${item.name}: too few games';
    final withinChance = compareWinRates(sa, sb) == WinRateVerdict.withinChance;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(
        'Against ${enemy.name} in the same lane: ${part(a, sa)} · ${part(b, sb)}'
        '${withinChance ? ' (within chance)' : ''}',
      ),
    );
  }
}
