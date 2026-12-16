import 'package:buildcheck/data/game_data_repository.dart';
import 'package:buildcheck/main.dart';
import 'package:buildcheck/router.dart';
import 'package:buildcheck/state/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fixtures.dart';

/// Pumps the whole app with fakes for every server, in a tall window so
/// that long lists are built.
Future<void> pumpApp(
  WidgetTester tester, {
  String location = '/',
  GameDataRepository? gameData,
  FakeAuthRepository? auth,
  FakeFavouritesRepository? favourites,
  FakeLiveGameRepository? liveGame,
  FakeStatsRepository? stats,
  Size size = const Size(500, 3000),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        initialLocationProvider.overrideWithValue(location),
        gameDataRepositoryProvider.overrideWithValue(
          gameData ?? FakeGameDataRepository(),
        ),
        authRepositoryProvider.overrideWithValue(auth ?? FakeAuthRepository()),
        favouritesRepositoryProvider.overrideWithValue(
          favourites ?? FakeFavouritesRepository(),
        ),
        liveGameRepositoryProvider.overrideWithValue(
          liveGame ?? FakeLiveGameRepository(),
        ),
        statsRepositoryProvider.overrideWithValue(
          stats ?? FakeStatsRepository(),
        ),
      ],
      child: const BuildCheckApp(),
    ),
  );
  await tester.pumpAndSettle();
}
