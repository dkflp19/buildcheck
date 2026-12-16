import 'package:buildcheck/data/game_data_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fixtures.dart';

/// A fake Data Dragon server. Set [offline] to make every request fail.
class FakeDataDragon {
  final requests = <String>[];
  bool offline = false;
  String version = '16.24.1';

  late final client = MockClient((request) async {
    requests.add(request.url.path);
    if (offline) throw http.ClientException('offline');
    final path = request.url.path;
    if (path.endsWith('versions.json')) return http.Response('["$version"]', 200);
    if (path.endsWith('champion.json')) return http.Response(championJson, 200);
    if (path.endsWith('item.json')) return http.Response(itemJson, 200);
    if (path.endsWith('runesReforged.json')) return http.Response(runesJson, 200);
    return http.Response('not found', 404);
  });
}

void main() {
  late FakeDataDragon server;
  late DataDragonRepository repository;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    server = FakeDataDragon();
    repository = DataDragonRepository(server.client, GameDataCache(prefs));
  });

  test('downloads the newest patch', () async {
    final data = await repository.load();
    expect(data.version, '16.24.1');
    expect(data.champions, hasLength(3));
    expect(data.fromCache, isFalse);
    expect(server.requests, hasLength(4)); // versions + 3 files
  });

  test('uses the saved copy when the patch has not changed', () async {
    await repository.load();
    server.requests.clear();

    final data = await repository.load();

    expect(server.requests, ['/api/versions.json']); // no file downloads
    expect(data.version, '16.24.1');
  });

  test('downloads again when a new patch is out', () async {
    await repository.load();
    server.version = '16.25.1';
    final data = await repository.load();
    expect(data.version, '16.25.1');
  });

  test('offline: falls back to the saved copy', () async {
    await repository.load();
    server.offline = true;

    final data = await repository.load();

    expect(data.fromCache, isTrue);
    expect(data.label, contains('offline'));
  });

  test('offline with nothing saved: a clear error', () async {
    server.offline = true;
    expect(
      repository.load(),
      throwsA(isA<GameDataException>().having(
        (e) => e.message, 'message', contains('No connection'),
      )),
    );
  });

  test('a server error is reported with its status code', () async {
    final failing = DataDragonRepository(
      MockClient((_) async => http.Response('oops', 503)),
      GameDataCache(await SharedPreferences.getInstance()),
    );
    expect(
      failing.load(),
      throwsA(isA<GameDataException>().having(
        (e) => e.message, 'message', contains('503'),
      )),
    );
  });
}
