import 'dart:async';

import 'package:cinemuse_app/core/application/l10n_provider.dart';
import 'package:cinemuse_app/core/error/app_failure.dart';
import 'package:cinemuse_app/core/presentation/theme/app_theme.dart';
import 'package:cinemuse_app/core/services/system/connectivity_service.dart';
import 'package:cinemuse_app/features/media/domain/media_item.dart';
import 'package:cinemuse_app/features/profile/application/agenda_providers.dart';
import 'package:cinemuse_app/features/profile/domain/agenda_event.dart';
import 'package:cinemuse_app/features/profile/presentation/widgets/agenda_widget.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:cinemuse_app/l10n/app_localizations_en.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/cursor_helpers.dart';
import 'package:cinemuse_app/core/application/provider_retry.dart';

class _ReloadCounter extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state++;
}

final _reloadCounterProvider = NotifierProvider<_ReloadCounter, int>(
  _ReloadCounter.new,
);

AgendaEvent _scrollEvent(String id, {bool isTbd = false}) => AgendaEvent(
  id: id,
  tmdbId: id.hashCode,
  title: id,
  releaseDate: isTbd ? DateTime(2099, 12, 31) : DateTime(2026, 12, 18),
  isTbd: isTbd,
  type: MediaKind.movie,
);

void main() {
  // REV-246: an agenda item showed the arrow cursor.
  testWidgets('an agenda item: the hand', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        retry: noProviderRetry,
        overrides: [
          agendaProvider.overrideWith(
            (ref) async => {
              AgendaGroup.today: [
                AgendaEvent(
                  id: 'movie_1',
                  tmdbId: 1,
                  title: 'Some Movie',
                  releaseDate: DateTime.now(),
                  type: MediaKind.movie,
                ),
              ],
            },
          ),
          connectivityProvider.overrideWith(
            (ref) => Stream.value(ConnectivityResult.wifi),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: AgendaWidget(isExpanded: true)),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    await expectHandOver(tester, find.text('Some Movie'));
  });

  group('errors show Retry (REV-237)', () {
    final l10n = AppLocalizationsEn();

    Future<void> pumpAgenda(
      WidgetTester tester, {
      required Future<Map<AgendaGroup, List<AgendaEvent>>> Function() load,
      ConnectivityResult connection = ConnectivityResult.wifi,
    }) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          retry: noProviderRetry,
          overrides: [
            agendaProvider.overrideWith((ref) => load()),
            connectivityProvider.overrideWith(
              (ref) => Stream.value(connection),
            ),
            localizationsProvider.overrideWithValue(l10n),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const Scaffold(body: AgendaWidget(isExpanded: true)),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    }

    testWidgets('a load error: its text and a Retry that loads again', (
      tester,
    ) async {
      var loads = 0;
      await pumpAgenda(
        tester,
        load: () async {
          loads++;
          throw const ServerFailure('dev text');
        },
      );

      expect(find.text(l10n.failureServer), findsOneWidget);
      await tester.tap(find.text(l10n.commonRetry));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(loads, 2);
    });

    testWidgets('offline: the offline text and a Retry', (tester) async {
      await pumpAgenda(
        tester,
        load: () async => {},
        connection: ConnectivityResult.none,
      );

      expect(find.text(l10n.offlineScreenTitle), findsOneWidget);
      expect(find.text(l10n.commonRetry), findsOneWidget);
    });
  });

  group('initial scroll position', () {
    final l10n = AppLocalizationsEn();

    List<AgendaEvent> recentEvents() => [
      for (var i = 0; i < 8; i++) _scrollEvent('Recent $i'),
    ];

    List<AgendaEvent> targetEvents(String prefix, {bool isTbd = false}) => [
      for (var i = 0; i < 6; i++) _scrollEvent('$prefix $i', isTbd: isTbd),
    ];

    Future<ProviderContainer> pumpBoundedAgenda(
      WidgetTester tester, {
      required GroupedAgenda Function(Ref ref) buildAgenda,
      Stream<ConnectivityResult>? connectivity,
    }) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ProviderScope(
          retry: noProviderRetry,
          overrides: [
            agendaProvider.overrideWith((ref) async => buildAgenda(ref)),
            connectivityProvider.overrideWith(
              (ref) => connectivity ?? Stream.value(ConnectivityResult.wifi),
            ),
            localizationsProvider.overrideWithValue(l10n),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const Scaffold(body: AgendaWidget()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return ProviderScope.containerOf(
        tester.element(find.byType(AgendaWidget)),
      );
    }

    double scrollOffset(WidgetTester tester) => tester
        .widget<CustomScrollView>(find.byType(CustomScrollView))
        .controller!
        .offset;

    void expectGroupAtTop(WidgetTester tester, String headerText) {
      expect(scrollOffset(tester), greaterThan(0));
      final scrollTop = tester.getTopLeft(find.byType(CustomScrollView)).dy;
      // The sticky header is 36 px tall with the label centred vertically.
      final headerCenterY = tester.getCenter(find.text(headerText)).dy;
      expect(headerCenterY, closeTo(scrollTop + 18.0, 2.0));
    }

    testWidgets('defaults to Today when Today has events', (tester) async {
      await pumpBoundedAgenda(
        tester,
        buildAgenda: (_) => {
          AgendaGroup.recentlyReleased: recentEvents(),
          AgendaGroup.today: targetEvents('Today'),
          AgendaGroup.tomorrow: targetEvents('Tomorrow'),
        },
      );

      expectGroupAtTop(tester, l10n.agendaToday.toUpperCase());
    });

    testWidgets('defaults to next release when Today is empty', (tester) async {
      await pumpBoundedAgenda(
        tester,
        buildAgenda: (_) => {
          AgendaGroup.recentlyReleased: recentEvents(),
          AgendaGroup.tomorrow: targetEvents('Tomorrow'),
          AgendaGroup.later: targetEvents('Later'),
        },
      );

      expectGroupAtTop(tester, l10n.agendaTomorrow.toUpperCase());
    });

    testWidgets('defaults to TBD when only Recently Released and TBD exist', (
      tester,
    ) async {
      await pumpBoundedAgenda(
        tester,
        buildAgenda: (_) => {
          AgendaGroup.recentlyReleased: recentEvents(),
          AgendaGroup.tbd: targetEvents('Tbd', isTbd: true),
        },
      );

      expectGroupAtTop(tester, l10n.agendaTbd.toUpperCase());
    });

    testWidgets('stays at position 0 when there is no next release', (
      tester,
    ) async {
      await pumpBoundedAgenda(
        tester,
        buildAgenda: (_) => {AgendaGroup.recentlyReleased: recentEvents()},
      );

      expect(scrollOffset(tester), 0.0);
      expect(find.text('Recent 0'), findsOneWidget);
    });

    testWidgets('keeps Today position across a watched-dependency reload', (
      tester,
    ) async {
      final container = await pumpBoundedAgenda(
        tester,
        buildAgenda: (ref) {
          ref.watch(_reloadCounterProvider);
          return {
            AgendaGroup.recentlyReleased: recentEvents(),
            AgendaGroup.today: targetEvents('Today'),
          };
        },
      );

      expectGroupAtTop(tester, l10n.agendaToday.toUpperCase());

      container.read(_reloadCounterProvider.notifier).bump();
      await tester.pumpAndSettle();

      expectGroupAtTop(tester, l10n.agendaToday.toUpperCase());
    });

    testWidgets('re-scrolls to Today after going offline and back online', (
      tester,
    ) async {
      final controller = StreamController<ConnectivityResult>();
      addTearDown(controller.close);
      controller.add(ConnectivityResult.wifi);

      await pumpBoundedAgenda(
        tester,
        buildAgenda: (_) => {
          AgendaGroup.recentlyReleased: recentEvents(),
          AgendaGroup.today: targetEvents('Today'),
        },
        connectivity: controller.stream,
      );

      expectGroupAtTop(tester, l10n.agendaToday.toUpperCase());

      controller.add(ConnectivityResult.none);
      await tester.pumpAndSettle();
      expect(find.text(l10n.offlineScreenTitle), findsOneWidget);

      controller.add(ConnectivityResult.wifi);
      await tester.pumpAndSettle();
      expectGroupAtTop(tester, l10n.agendaToday.toUpperCase());
    });
  });
}
