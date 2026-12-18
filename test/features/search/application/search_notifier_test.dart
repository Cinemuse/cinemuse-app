import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cinemuse_app/core/error/app_failure.dart';
import 'package:cinemuse_app/features/search/application/search_provider.dart';
import 'package:cinemuse_app/features/search/application/search_state.dart';
import 'package:cinemuse_app/features/media/data/tmdb_service.dart';
import 'package:cinemuse_app/features/media/domain/search_result.dart';
import 'package:cinemuse_app/features/profile/application/profile_providers.dart';
import 'package:mocktail/mocktail.dart';
import 'package:cinemuse_app/core/application/provider_retry.dart';

class MockTmdbService extends Mock implements TmdbService {}

typedef _Page = TmdbPage<SearchResult>;

/// A page of TMDB's search answer [results], read as the app reads it.
_Page _tmdbPage(List<Map<String, dynamic>> results, {int totalPages = 1}) => (
  results: results.map(SearchResult.fromTmdbMap).toList(),
  totalPages: totalPages,
  totalResults: results.length,
);

/// The name a title result shows.
String? _title(SearchResult r) => (r as TitleResult).title.titleEn;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ProviderContainer container;
  late MockTmdbService mockTmdbService;

  group('SearchNotifier History Tests', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({
        'search_history_u1': ['initial 1', 'initial 2'],
      });

      mockTmdbService = MockTmdbService();

      container = ProviderContainer(
        retry: noProviderRetry,
        overrides: [
          tmdbServiceProvider.overrideWithValue(mockTmdbService),
          userIdProvider.overrideWithValue('u1'),
        ],
      );
    });

    tearDown(() {
      container.dispose();
    });

    test('Loads initial search history from SharedPreferences', () async {
      container.read(searchProvider.notifier);
      // Wait for async load to finish
      await Future.delayed(Duration.zero);

      final state = container.read(searchProvider);
      expect(state.searchHistory, equals(['initial 1', 'initial 2']));
    });

    test('addToHistory adds item to the top of history and saves', () async {
      final notifier = container.read(searchProvider.notifier);
      await Future.delayed(Duration.zero);

      await notifier.addToHistory('new search');

      final state = container.read(searchProvider);
      expect(
        state.searchHistory,
        equals(['new search', 'initial 1', 'initial 2']),
      );

      final prefs = await SharedPreferences.getInstance();
      expect(
        prefs.getStringList('search_history_u1'),
        equals(['new search', 'initial 1', 'initial 2']),
      );
    });

    test('addToHistory removes duplicates and moves them to top', () async {
      final notifier = container.read(searchProvider.notifier);
      await Future.delayed(Duration.zero);

      await notifier.addToHistory('initial 2');

      final state = container.read(searchProvider);
      expect(state.searchHistory, equals(['initial 2', 'initial 1']));

      final prefs = await SharedPreferences.getInstance();
      expect(
        prefs.getStringList('search_history_u1'),
        equals(['initial 2', 'initial 1']),
      );
    });

    test('addToHistory limits search history length to 20', () async {
      final notifier = container.read(searchProvider.notifier);
      await Future.delayed(Duration.zero);

      for (int i = 0; i < 25; i++) {
        await notifier.addToHistory('search $i');
      }

      final state = container.read(searchProvider);
      expect(state.searchHistory.length, equals(20));
      expect(state.searchHistory.first, equals('search 24'));
      expect(state.searchHistory.last, equals('search 5'));
    });

    test('removeFromHistory removes a single query from history', () async {
      final notifier = container.read(searchProvider.notifier);
      await Future.delayed(Duration.zero);

      await notifier.removeFromHistory('initial 1');

      final state = container.read(searchProvider);
      expect(state.searchHistory, equals(['initial 2']));

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getStringList('search_history_u1'), equals(['initial 2']));
    });

    test('clearHistory removes all queries from history', () async {
      final notifier = container.read(searchProvider.notifier);
      await Future.delayed(Duration.zero);

      await notifier.clearHistory();

      final state = container.read(searchProvider);
      expect(state.searchHistory, isEmpty);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getStringList('search_history_u1'), isNull);
    });
  });

  group('SearchNotifier stale answers (REV-53)', () {
    _Page page(String name, int count, {int totalPages = 1}) => _tmdbPage([
      for (var i = 0; i < count; i++)
        {'id': i, 'media_type': 'movie', 'title': '$name $i'},
    ], totalPages: totalPages);

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      mockTmdbService = MockTmdbService();
      container = ProviderContainer(
        retry: noProviderRetry,
        overrides: [
          tmdbServiceProvider.overrideWithValue(mockTmdbService),
          userIdProvider.overrideWithValue('u1'),
        ],
      );
    });

    tearDown(() => container.dispose());

    test('an old answer arriving last does not replace the new one', () async {
      final bat = Completer<_Page>();
      final batman = Completer<_Page>();
      when(
        () => mockTmdbService.searchMulti('bat', page: 1),
      ).thenAnswer((_) => bat.future);
      when(
        () => mockTmdbService.searchMulti('batman', page: 1),
      ).thenAnswer((_) => batman.future);
      final notifier = container.read(searchProvider.notifier);

      final first = notifier.search('bat');
      final second = notifier.search('batman');
      batman.complete(page('batman', 1));
      await second;
      bat.complete(page('bat', 3));
      await first;

      final state = container.read(searchProvider);
      expect(state.query, 'batman');
      expect(_title(state.results.single), 'batman 0');
    });

    test('page 4 of an old query is not added to the new results', () async {
      final oldPage4 = Completer<_Page>();
      when(
        () => mockTmdbService.searchMulti('bat', page: 1),
      ).thenAnswer((_) async => page('bat', 20, totalPages: 4));
      when(
        () => mockTmdbService.searchMulti('bat', page: 2),
      ).thenAnswer((_) async => page('bat p2', 20, totalPages: 4));
      when(
        () => mockTmdbService.searchMulti('bat', page: 3),
      ).thenAnswer((_) async => page('bat p3', 20, totalPages: 4));
      when(
        () => mockTmdbService.searchMulti('bat', page: 4),
      ).thenAnswer((_) => oldPage4.future);
      when(
        () => mockTmdbService.searchMulti('batman', page: 1),
      ).thenAnswer((_) async => page('batman', 1));
      final notifier = container.read(searchProvider.notifier);

      await notifier.search('bat');
      final more = notifier.loadMore();
      await notifier.search('batman');
      oldPage4.complete(page('bat page 4', 5, totalPages: 4));
      await more;

      final state = container.read(searchProvider);
      expect(state.results.map(_title), ['batman 0']);
    });

    test('Enter after typing searches only once', () async {
      when(
        () => mockTmdbService.searchMulti('dune', page: 1),
      ).thenAnswer((_) async => page('dune', 1));
      final notifier = container.read(searchProvider.notifier);

      notifier.onQueryChanged('dune');
      await notifier.search('dune');
      await Future<void>.delayed(const Duration(milliseconds: 600));

      verify(() => mockTmdbService.searchMulti('dune', page: 1)).called(1);
    });

    test(
      'a show, a movie and a person with the same id are all kept (REV-62)',
      () async {
        when(() => mockTmdbService.searchMulti('x', page: 1)).thenAnswer(
          (_) async => _tmdbPage([
            {'id': 7, 'media_type': 'movie'},
          ], totalPages: 4),
        );
        when(
          () => mockTmdbService.searchMulti('x', page: 2),
        ).thenAnswer((_) async => _tmdbPage([], totalPages: 4));
        when(
          () => mockTmdbService.searchMulti('x', page: 3),
        ).thenAnswer((_) async => _tmdbPage([], totalPages: 4));
        when(() => mockTmdbService.searchMulti('x', page: 4)).thenAnswer(
          (_) async => _tmdbPage([
            {'id': 7, 'media_type': 'tv'},
            {'id': 7, 'media_type': 'movie'},
            {'id': 7, 'media_type': 'person'},
          ], totalPages: 4),
        );
        final notifier = container.read(searchProvider.notifier);

        await notifier.search('x');
        await notifier.loadMore();

        final state = container.read(searchProvider);
        expect(state.results.map((r) => r.key), [
          'movie:7',
          'tv:7',
          'person:7',
        ]);
        expect(state.hasMore, isFalse);
      },
    );

    test(
      'hasMore follows TMDB total_pages, not the page size (REV-62)',
      () async {
        when(
          () => mockTmdbService.searchMulti('one', page: 1),
        ).thenAnswer((_) async => page('one', 20));
        final notifier = container.read(searchProvider.notifier);

        await notifier.search('one');

        final state = container.read(searchProvider);
        expect(state.page, 1);
        expect(state.hasMore, isFalse);
      },
    );
  });

  group('SearchNotifier parallel 3-page fetch and ranking', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      mockTmdbService = MockTmdbService();
      container = ProviderContainer(
        retry: noProviderRetry,
        overrides: [
          tmdbServiceProvider.overrideWithValue(mockTmdbService),
          userIdProvider.overrideWithValue('u1'),
        ],
      );
    });

    tearDown(() => container.dispose());

    test(
      'fetches pages 1-3 in parallel, deduplicates, ranks page 2 hit to top, and loadMore fetches page 4',
      () async {
        when(() => mockTmdbService.searchMulti('oppen', page: 1)).thenAnswer(
          (_) async => _tmdbPage([
            {
              'id': 1,
              'media_type': 'tv',
              'name': 'Oppen und Ehrlich',
              'popularity': 2.1,
              'vote_count': 1,
            },
          ], totalPages: 5),
        );
        when(() => mockTmdbService.searchMulti('oppen', page: 2)).thenAnswer(
          (_) async => _tmdbPage([
            {
              'id': 1,
              'media_type': 'tv',
              'name': 'Oppen und Ehrlich',
              'popularity': 2.1,
              'vote_count': 1,
            },
            {
              'id': 2,
              'media_type': 'movie',
              'title': 'Oppenheimer',
              'release_date': '2023-07-21',
              'popularity': 68.3,
              'vote_count': 13176,
              'poster_path': '/opp.jpg',
            },
          ], totalPages: 5),
        );
        when(() => mockTmdbService.searchMulti('oppen', page: 3)).thenAnswer(
          (_) async => _tmdbPage([
            {
              'id': 3,
              'media_type': 'person',
              'name': 'Alan Oppenheimer',
              'popularity': 1.4,
              'profile_path': '/alan.jpg',
            },
          ], totalPages: 5),
        );
        when(() => mockTmdbService.searchMulti('oppen', page: 4)).thenAnswer(
          (_) async => _tmdbPage([
            {
              'id': 4,
              'media_type': 'movie',
              'title': 'Oppenheimer Page 4',
              'popularity': 999.0,
              'vote_count': 50000,
              'poster_path': '/p4.jpg',
            },
          ], totalPages: 5),
        );

        final notifier = container.read(searchProvider.notifier);
        await notifier.search('oppen');

        final afterInitial = container.read(searchProvider);
        expect(afterInitial.status, SearchStatus.loaded);
        expect(afterInitial.page, 3);
        expect(afterInitial.hasMore, isTrue);
        expect(afterInitial.results.map((r) => r.key), [
          'movie:2',
          'person:3',
          'tv:1',
        ]);

        await notifier.loadMore();

        final afterMore = container.read(searchProvider);
        verify(() => mockTmdbService.searchMulti('oppen', page: 4)).called(1);
        expect(afterMore.page, 4);
        expect(afterMore.hasMore, isTrue);
        // Page 4+ results append without reshuffling the already-shown top 3.
        expect(afterMore.results.map((r) => r.key), [
          'movie:2',
          'person:3',
          'tv:1',
          'movie:4',
        ]);
      },
    );

    test(
      'keeps page 1 results when page 2 fails and lets loadMore retry page 2',
      () async {
        when(() => mockTmdbService.searchMulti('heat', page: 1)).thenAnswer(
          (_) async => _tmdbPage([
            {'id': 10, 'media_type': 'movie', 'title': 'Heat'},
          ], totalPages: 4),
        );
        when(
          () => mockTmdbService.searchMulti('heat', page: 2),
        ).thenThrow(const NetworkFailure('timeout'));
        when(() => mockTmdbService.searchMulti('heat', page: 3)).thenAnswer(
          (_) async => _tmdbPage([
            {'id': 30, 'media_type': 'movie', 'title': 'Heat 3'},
          ], totalPages: 4),
        );

        final notifier = container.read(searchProvider.notifier);
        await notifier.search('heat');

        final state = container.read(searchProvider);
        expect(state.status, SearchStatus.loaded);
        expect(state.page, 1);
        expect(state.hasMore, isTrue);
        expect(state.results.map((r) => r.key), ['movie:10']);

        when(() => mockTmdbService.searchMulti('heat', page: 2)).thenAnswer(
          (_) async => _tmdbPage([
            {'id': 20, 'media_type': 'movie', 'title': 'The Heat'},
          ], totalPages: 4),
        );

        await notifier.loadMore();

        verify(() => mockTmdbService.searchMulti('heat', page: 2)).called(2);
        expect(container.read(searchProvider).page, 2);
        expect(container.read(searchProvider).results.map((r) => r.key), [
          'movie:10',
          'movie:20',
        ]);
      },
    );

    test('sets error status when page 1 fails', () async {
      when(
        () => mockTmdbService.searchMulti('fail', page: 1),
      ).thenThrow(const NetworkFailure('offline'));
      when(
        () => mockTmdbService.searchMulti('fail', page: 2),
      ).thenAnswer((_) async => _tmdbPage([], totalPages: 1));
      when(
        () => mockTmdbService.searchMulti('fail', page: 3),
      ).thenAnswer((_) async => _tmdbPage([], totalPages: 1));

      final notifier = container.read(searchProvider.notifier);
      await notifier.search('fail');

      final state = container.read(searchProvider);
      expect(state.status, SearchStatus.error);
      expect(state.errorMessage, isNotNull);
    });
  });

  group('SearchNotifier history per account (REV-62)', () {
    test('another account does not see the history', () async {
      SharedPreferences.setMockInitialValues({
        'search_history_u1': ['mine'],
      });
      final other = ProviderContainer(
        retry: noProviderRetry,
        overrides: [
          tmdbServiceProvider.overrideWithValue(MockTmdbService()),
          userIdProvider.overrideWithValue('u2'),
        ],
      );
      addTearDown(other.dispose);

      other.read(searchProvider.notifier);
      await Future.delayed(Duration.zero);

      expect(other.read(searchProvider).searchHistory, isEmpty);
    });

    test('the old device-wide history is deleted', () async {
      SharedPreferences.setMockInitialValues({
        'global_search_history': ['someone else'],
      });
      final c = ProviderContainer(
        retry: noProviderRetry,
        overrides: [
          tmdbServiceProvider.overrideWithValue(MockTmdbService()),
          userIdProvider.overrideWithValue('u1'),
        ],
      );
      addTearDown(c.dispose);

      c.read(searchProvider.notifier);
      await Future.delayed(Duration.zero);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getStringList('global_search_history'), isNull);
      expect(c.read(searchProvider).searchHistory, isEmpty);
    });
  });
}
