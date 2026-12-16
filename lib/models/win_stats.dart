import 'dart:math' as math;

/// Games and wins for one item (or anything else).
class WinStat {
  const WinStat({required this.games, required this.wins});

  static const zero = WinStat(games: 0, wins: 0);

  final int games;
  final int wins;

  double get rate => games == 0 ? 0 : wins / games;

  /// Below this many games the win rate is not shown at all.
  static const minGames = 20;

  bool get enough => games >= minGames;

  /// The 95 % Wilson interval: where the true win rate probably is.
  ({double low, double high}) get interval {
    if (games == 0) return (low: 0, high: 1);
    const z = 1.96;
    final n = games.toDouble();
    final p = rate;
    final centre = (p + z * z / (2 * n)) / (1 + z * z / n);
    final margin =
        z * math.sqrt(p * (1 - p) / n + z * z / (4 * n * n)) / (1 + z * z / n);
    return (low: centre - margin, high: centre + margin);
  }

  WinStat operator +(WinStat other) =>
      WinStat(games: games + other.games, wins: wins + other.wins);
}

/// Win rates per item for one champion, from one or two patches.
class ItemWinRates {
  const ItemWinRates({required this.patchLabel, required this.byItem});

  static const empty = ItemWinRates(patchLabel: '', byItem: {});

  /// For example 'patch 16.24' or 'patches 16.23–16.24'.
  final String patchLabel;
  final Map<String, WinStat> byItem;

  WinStat of(String itemId) => byItem[itemId] ?? WinStat.zero;
}

/// The patch of a Data Dragon version: '16.24.1' gives '16.24'.
String patchOf(String version) => version.split('.').take(2).join('.');

/// The patch before [patch]: '16.24' gives '16.23'; null for the first
/// patch of a season, where the previous one is a different game balance.
String? previousPatch(String patch) {
  final parts = patch.split('.');
  final minor = int.tryParse(parts.length > 1 ? parts[1] : '');
  if (minor == null || minor <= 1) return null;
  return '${parts[0]}.${minor - 1}';
}

/// Uses the current patch when it has enough games for this champion,
/// otherwise adds the previous patch, so a new patch is not empty.
ItemWinRates combinePatches({
  required String current,
  required Map<String, WinStat> currentRows,
  String? previous,
  Map<String, WinStat> previousRows = const {},
  int enoughGamesForPatch = 200,
}) {
  final currentGames = currentRows.values.fold(0, (sum, s) => sum + s.games);
  if (previous == null || currentGames >= enoughGamesForPatch * 6) {
    // About six item rows per game, so this is roughly that many games.
    return ItemWinRates(patchLabel: 'patch $current', byItem: currentRows);
  }
  final merged = <String, WinStat>{...previousRows};
  currentRows.forEach((id, s) => merged[id] = (merged[id] ?? WinStat.zero) + s);
  return ItemWinRates(patchLabel: 'patches $previous–$current', byItem: merged);
}

enum WinRateVerdict {
  /// One of the items has too few games.
  notEnoughData,

  /// The gap could easily be chance.
  withinChance,

  /// The gap is larger than chance (95 % confidence).
  clearDifference,
}

/// Compares two win rates with a two-proportion z-test.
WinRateVerdict compareWinRates(WinStat a, WinStat b) {
  if (!a.enough || !b.enough) return WinRateVerdict.notEnoughData;
  final pooled = (a.wins + b.wins) / (a.games + b.games);
  final se = math.sqrt(pooled * (1 - pooled) * (1 / a.games + 1 / b.games));
  if (se == 0) return WinRateVerdict.withinChance;
  final z = (a.rate - b.rate).abs() / se;
  return z >= 1.96 ? WinRateVerdict.clearDifference : WinRateVerdict.withinChance;
}

/// '53.1 %'.
String formatRate(double rate) => '${(rate * 100).toStringAsFixed(1)} %';
