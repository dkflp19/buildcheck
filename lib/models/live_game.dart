/// A player's Riot ID, such as "Faker#KR1": a game name and a tag line.
class RiotId {
  const RiotId(this.gameName, this.tagLine);

  final String gameName;
  final String tagLine;

  @override
  String toString() => '$gameName#$tagLine';

  /// Reads "Name#TAG". Returns null when there is no '#', or a part is
  /// empty or too long (Riot allows 3–16 characters for the name and 3–5
  /// for the tag).
  static RiotId? tryParse(String input) {
    final i = input.lastIndexOf('#');
    if (i <= 0 || i == input.length - 1) return null;
    final name = input.substring(0, i).trim();
    final tag = input.substring(i + 1).trim();
    if (name.length < 3 || name.length > 16) return null;
    if (tag.length < 3 || tag.length > 5) return null;
    return RiotId(name, tag);
  }
}

/// The Riot servers ("platforms") a player can play on.
const riotPlatforms = <String, String>{
  'eun1': 'Europe Nordic & East',
  'euw1': 'Europe West',
  'na1': 'North America',
  'kr': 'Korea',
  'br1': 'Brazil',
  'tr1': 'Turkey',
  'jp1': 'Japan',
  'oc1': 'Oceania',
};

/// The champions in a game that is running now, by Riot's numeric IDs.
/// Only champions: the server sends no names of other players.
class LiveGame {
  const LiveGame({
    required this.championKey,
    required this.allyKeys,
    required this.enemyKeys,
  });

  factory LiveGame.fromJson(Map<String, dynamic> json) => LiveGame(
    championKey: (json['champion'] as num).toInt(),
    allyKeys: [for (final k in json['allies'] as List<dynamic>) (k as num).toInt()],
    enemyKeys: [for (final k in json['enemies'] as List<dynamic>) (k as num).toInt()],
  );

  /// The champion the player plays.
  final int championKey;
  final List<int> allyKeys;
  final List<int> enemyKeys;
}
