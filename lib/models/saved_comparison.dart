/// A comparison the user saved: a champion and two items.
///
/// Immutable, and compared by value, so the same comparison saved twice is
/// recognised as the same favourite.
class SavedComparison {
  const SavedComparison({
    required this.championId,
    required this.itemA,
    required this.itemB,
  });

  final String championId;
  final String itemA;
  final String itemB;

  /// The address that opens this comparison.
  String get location => '/champion/$championId/compare/$itemA/$itemB';

  /// A compact form for storage: 'Darius|3123|3075'.
  String encode() => '$championId|$itemA|$itemB';

  /// The comparison stored by [encode], or null when [s] is not one.
  static SavedComparison? tryParse(String s) {
    final parts = s.split('|');
    if (parts.length != 3 || parts.any((p) => p.isEmpty)) return null;
    return SavedComparison(championId: parts[0], itemA: parts[1], itemB: parts[2]);
  }

  @override
  bool operator ==(Object other) =>
      other is SavedComparison &&
      other.championId == championId &&
      other.itemA == itemA &&
      other.itemB == itemB;

  @override
  int get hashCode => Object.hash(championId, itemA, itemB);
}
