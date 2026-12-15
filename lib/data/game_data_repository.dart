import '../models/game_data.dart';
import 'sample_game_data.dart';

/// Where champions and items come from.
///
/// The prototype uses sample data. In sprint 3 a repository that reads
/// Data Dragon (through our backend) replaces it without changing screens.
abstract interface class GameDataRepository {
  List<Champion> champions();
  List<Item> items();

  /// Which data the app shows, for example a patch number.
  String get dataLabel;
}

class SampleGameDataRepository implements GameDataRepository {
  const SampleGameDataRepository();

  @override
  List<Champion> champions() => sampleChampions;

  @override
  List<Item> items() => sampleItems;

  @override
  String get dataLabel => sampleDataLabel;
}
