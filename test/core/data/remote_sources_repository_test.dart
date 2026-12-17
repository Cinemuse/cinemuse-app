import 'dart:async';
import 'dart:io';

import 'package:cinemuse_app/core/application/provider_retry.dart';
import 'package:cinemuse_app/core/data/remote_sources_repository.dart';
import 'package:cinemuse_app/core/error/app_failure.dart';
import 'package:cinemuse_app/core/services/system/supabase_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _MockSupabaseClient extends Mock implements SupabaseClient {}

class _FakeTable extends Fake implements SupabaseQueryBuilder {
  final List<Map<String, dynamic>>? rows;
  final selects = <String>[];

  _FakeTable([this.rows]);

  @override
  PostgrestFilterBuilder<List<Map<String, dynamic>>> select([
    String columns = '*',
  ]) {
    selects.add(columns);
    return _FakeFilter(rows);
  }
}

class _FakeFilter extends Fake
    implements PostgrestFilterBuilder<List<Map<String, dynamic>>> {
  final List<Map<String, dynamic>>? rows;

  _FakeFilter(this.rows);

  @override
  PostgrestFilterBuilder<List<Map<String, dynamic>>> eq(
    String column,
    Object value,
  ) => this;

  @override
  PostgrestTransformBuilder<List<Map<String, dynamic>>> order(
    String column, {
    bool ascending = false,
    bool nullsFirst = false,
    String? referencedTable,
  }) => this;

  @override
  Future<R> then<R>(
    FutureOr<R> Function(List<Map<String, dynamic>> value) onValue, {
    Function? onError,
  }) {
    final result = rows == null
        ? Future<List<Map<String, dynamic>>>.error(
            const SocketException('offline'),
          )
        : Future.value(rows!);
    return result.then(onValue, onError: onError);
  }
}

void main() {
  late _MockSupabaseClient client;

  void serve(_FakeTable table) {
    when(() => client.from('remote_sources')).thenAnswer((_) => table);
  }

  Map<String, dynamic> sampleRow(String key, String name) => {
    'address_key': key,
    'kind': 'stream',
    'categories': ['movie', 'tv'],
    'script': 'async function run() { return []; }',
    'enabled': true,
    'updated_at': '2026-12-12T12:00:00Z',
    'server_addresses': {
      'address': 'https://$key.example',
      'display_name': name,
    },
  };

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    client = _MockSupabaseClient();
  });

  group('RemoteSourcesRepository.load', () {
    test(
      'loads from server and keeps a device copy for offline starts',
      () async {
        serve(_FakeTable([sampleRow('src_m1', 'Movie Site')]));
        final first = await RemoteSourcesRepository(client).load();
        expect(first.enabledByKind('stream'), hasLength(1));
        expect(first.byKey('src_m1', 'stream')?.displayName, 'Movie Site');

        serve(_FakeTable());
        final offline = await RemoteSourcesRepository(client).load();
        expect(
          offline.byKey('src_m1', 'stream')?.baseUrl,
          'https://src_m1.example',
        );
      },
    );

    test('offline without a saved copy throws NetworkFailure', () async {
      serve(_FakeTable());
      await expectLater(
        RemoteSourcesRepository(client).load(),
        throwsA(isA<NetworkFailure>()),
      );
    });
  });

  group('remoteSourcesProvider', () {
    ProviderContainer container() {
      final c = ProviderContainer(
        retry: noProviderRetry,
        overrides: [supabaseClientProvider.overrideWithValue(client)],
      );
      addTearDown(c.dispose);
      return c;
    }

    test('downloads once per session on success', () async {
      final table = _FakeTable([sampleRow('src_m1', 'Movie Site')]);
      serve(table);
      final c = container();

      await c.read(remoteSourcesProvider.future);
      await Future<void>.delayed(Duration.zero);
      await c.read(remoteSourcesProvider.future);

      expect(table.selects, hasLength(1));
    });

    test('retries on next read after a failed download', () async {
      serve(_FakeTable());
      final c = container();

      await expectLater(
        c.read(remoteSourcesProvider.future),
        throwsA(isA<NetworkFailure>()),
      );
      await Future<void>.delayed(Duration.zero);
      serve(_FakeTable([sampleRow('src_m1', 'Movie Site')]));

      final sources = await c.read(remoteSourcesProvider.future);
      expect(sources.enabledByKind('stream'), hasLength(1));
    });
  });
}
