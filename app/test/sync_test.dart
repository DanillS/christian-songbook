import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:songbook/core/api/api_client.dart';
import 'package:songbook/core/db/app_database.dart';
import 'package:songbook/core/repos/favorite_repository.dart';
import 'package:songbook/core/repos/setlist_repository.dart';
import 'package:songbook/core/repos/submission_repository.dart';
import 'package:songbook/core/sync/sync_service.dart';

void main() {
  const jsonHeaders = {'content-type': 'application/json; charset=utf-8'};
  late AppDatabase database;
  late Directory tempDir;

  setUp(() {
    final seed = File('assets/seed/songs.sqlite');
    expect(seed.existsSync(), isTrue, reason: 'run content_cli build first');
    tempDir = Directory.systemTemp.createTempSync('songbook_sync_test_');
    database =
        AppDatabase.openFile(seed.copySync('${tempDir.path}/test.sqlite'));
  });

  tearDown(() {
    database.close();
    tempDir.deleteSync(recursive: true);
  });

  test('sync pushes local data and pulls remote data', () async {
    final requests = <String>[];
    final bodies = <String, String>{};

    final httpClient = MockClient((request) async {
      final route = '${request.method} ${request.url.path}';
      requests.add(route);
      bodies[route] = request.body;

      switch (route) {
        case 'POST /auth/anonymous':
          return http.Response(
            jsonEncode({'token': 'test-token', 'userId': 'dev_device'}),
            200,
          );
        case 'POST /favorites':
          return http.Response('{}', 200);
        case 'POST /collections':
          return http.Response(jsonEncode({'id': 'remote-collection-1'}), 201);
        case 'POST /submissions':
          return http.Response(
            jsonEncode({'id': 'remote-submission-1', 'status': 'pending'}),
            201,
          );
        case 'GET /sync':
          return http.Response(
            jsonEncode({
              'cursor': 1700000200,
              'since': 0,
              'favorites': [
                {'song_id': 13, 'created_at': 1700000100},
              ],
              'collections': [
                {
                  'id': 'remote-collection-2',
                  'title': 'Сборник с другого устройства',
                  'is_public': 0,
                  'share_slug': null,
                  'updated_at': 1700000150,
                },
              ],
              'collectionItems': [
                {
                  'collection_id': 'remote-collection-2',
                  'song_id': 14,
                  'position': 1,
                  'key_override': null,
                },
              ],
              'packs': [],
            }),
            200,
            headers: jsonHeaders,
          );
        case 'GET /submissions/mine':
          return http.Response(
            jsonEncode({
              'items': [
                {
                  'id': 'remote-submission-1',
                  'type': 'song_text',
                  'status': 'approved',
                  'moderator_comment': 'Спасибо!',
                  'created_at': 1700000000,
                },
              ],
            }),
            200,
            headers: jsonHeaders,
          );
        default:
          return http.Response('{"error":"not_found"}', 404);
      }
    });

    // Local state: one favourite, one setlist, one queued submission.
    await FavoriteRepository(database).toggle(11);
    final setlists = SetlistRepository(database);
    final localSetlist = await setlists.create('Наше служение');
    await setlists.addSong(localSetlist, 12);

    final submissions = SubmissionRepository(database);
    final localSubmission = await submissions.create(
      type: 'song_text',
      payload: {'title': 'Новая песня', 'stanzas': []},
    );

    final api = ApiClient(baseUrl: 'https://api.test', client: httpClient);
    final summary = await SyncService(
      database,
      api,
      deviceId: 'device-12345678',
    ).run();

    expect(summary.favoritesPushed, 1);
    expect(summary.collectionsPushed, 1);
    expect(summary.submissionsPushed, 1);
    expect(summary.favoritesPulled, 1);
    expect(summary.collectionsPulled, 1);

    // Requests carry the auth token once the session is issued.
    expect(requests, contains('POST /auth/anonymous'));
    expect(requests, contains('POST /favorites'));
    expect(requests, contains('POST /collections'));
    expect(requests, contains('POST /submissions'));
    expect(requests, contains('GET /sync'));

    expect(
      jsonDecode(bodies['POST /favorites']!)['songId'],
      11,
    );
    expect(
      jsonDecode(bodies['POST /submissions']!)['payload']['title'],
      'Новая песня',
    );

    // Local collection got a remote id, submission status synced back.
    final remoteIds = database.db.select(
      'SELECT remote_id FROM collection WHERE id = ?',
      [localSetlist],
    );
    expect(remoteIds.single['remote_id'], 'remote-collection-1');

    final submissionRow = database.db.select(
      'SELECT status, remote_id FROM submission WHERE id = ?',
      [localSubmission],
    );
    expect(submissionRow.single['remote_id'], 'remote-submission-1');
    expect(submissionRow.single['status'], 'approved');

    // Remote favourite and collection were pulled into the local database.
    final favorite = database.db.select(
      'SELECT song_id FROM favorite WHERE song_id = ?',
      [13],
    );
    expect(favorite, isNotEmpty);

    final pulled = database.db.select(
      'SELECT id, title FROM collection WHERE remote_id = ?',
      ['remote-collection-2'],
    );
    expect(pulled.single['title'], 'Сборник с другого устройства');
    final pulledItems = await setlists.items(pulled.single['id'] as int);
    expect(pulledItems.single.songNumber, 14);

    expect(database.meta('last_sync'), isNotNull);

    final repeat = await SyncService(
      database,
      api,
      deviceId: 'device-12345678',
    ).run();
    expect(
      repeat.favoritesPushed,
      0,
      reason: 'already pushed favourites must not be reported again',
    );
  });

  test('sync is safe to repeat (idempotent)', () async {
    var collectionsCreated = 0;
    final httpClient = MockClient((request) async {
      final route = '${request.method} ${request.url.path}';
      switch (route) {
        case 'POST /auth/anonymous':
          return http.Response(
            jsonEncode({'token': 'test-token', 'userId': 'dev_device'}),
            200,
          );
        case 'POST /favorites':
          return http.Response('{}', 200);
        case 'POST /collections':
          collectionsCreated++;
          return http.Response(jsonEncode({'id': 'remote-collection-1'}), 201);
        case 'GET /sync':
          return http.Response(
            '{"cursor":1,"favorites":[],"collections":[],"collectionItems":[],"packs":[]}',
            200,
          );
        case 'GET /submissions/mine':
          return http.Response('{"items":[]}', 200);
        default:
          return http.Response('{}', 200);
      }
    });

    final setlists = SetlistRepository(database);
    final id = await setlists.create('Повторяемый сборник');
    await setlists.addSong(id, 11);

    final api = ApiClient(baseUrl: 'https://api.test', client: httpClient);
    final service = SyncService(database, api, deviceId: 'device-12345678');
    await service.run();
    await service.run();

    expect(collectionsCreated, 1,
        reason: 'collection is uploaded once, then reused');
  });
}
