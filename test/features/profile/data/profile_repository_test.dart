import 'dart:convert';
import 'dart:io';

import 'package:cinemuse_app/core/data/database.dart';
import 'package:cinemuse_app/core/error/app_failure.dart';
import 'package:cinemuse_app/features/profile/data/profile_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _MockDatabase extends Mock implements AppDatabase {}

/// A server on this computer that answers with [rows] by table, or with an
/// error for a table it doesn't have, and notes what it was asked.
Future<(ProfileRepository, List<Uri>)> _serve(
  Map<String, List<Map<String, dynamic>>> rows,
) async {
  final asked = <Uri>[];
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  addTearDown(() => server.close(force: true));
  server.listen((request) async {
    asked.add(request.uri);
    final answer = rows[request.uri.pathSegments.last];
    request.response
      ..statusCode = answer == null ? 403 : 200
      ..headers.contentType = ContentType.json
      ..write(jsonEncode(answer ?? {'message': 'refused', 'code': '42501'}));
    await request.response.close();
  });
  final client = SupabaseClient('http://127.0.0.1:${server.port}', 'key');
  addTearDown(client.dispose);
  return (ProfileRepository(client, _MockDatabase()), asked);
}

void main() {
  group('hasTitles', () {
    test('no watched title and no list with one in it: false', () async {
      final (repository, asked) = await _serve({
        'watch_history': [],
        'lists': [],
      });

      expect(await repository.hasTitles('user-a'), isFalse);
      for (final uri in asked) {
        expect(uri.queryParameters['user_id'], 'eq.user-a');
      }
      // Every account has its two empty lists: they must not count.
      final lists = asked.singleWhere((u) => u.path.endsWith('/lists'));
      expect(lists.queryParameters['select'], contains('list_items!inner'));
    });

    test('one watched title, or one in a list: true', () async {
      final (watched, _) = await _serve({
        'watch_history': [
          {'tmdb_id': 1},
        ],
        'lists': [],
      });
      expect(await watched.hasTitles('user-a'), isTrue);

      final (listed, _) = await _serve({
        'watch_history': [],
        'lists': [
          {
            'id': 'watchlist',
            'list_items': [
              {'list_id': 'watchlist'},
            ],
          },
        ],
      });
      expect(await listed.hasTitles('user-a'), isTrue);
    });

    test('an answer that never came is a failure, not "none"', () async {
      final (repository, _) = await _serve({'watch_history': []});

      await expectLater(
        repository.hasTitles('user-a'),
        throwsA(isA<AppFailure>()),
      );
    });
  });
}
