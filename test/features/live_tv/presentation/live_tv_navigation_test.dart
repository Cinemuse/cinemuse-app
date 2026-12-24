import 'dart:async';
import 'package:flutter/gestures.dart'
    show PointerDeviceKind, kDoubleTapTimeout;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart' as mkv;
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cinemuse_app/core/presentation/theme/app_theme.dart';
import 'package:cinemuse_app/core/utils/platform_info.dart';
import 'package:cinemuse_app/features/live_tv/application/live_tv_providers.dart';
import 'package:cinemuse_app/features/live_tv/application/minute_clock_provider.dart';
import 'package:cinemuse_app/features/live_tv/domain/channel_model.dart';
import 'package:cinemuse_app/features/live_tv/domain/stream_link.dart';
import 'package:cinemuse_app/features/live_tv/presentation/widgets/channel_list_tile.dart';
import 'package:cinemuse_app/features/live_tv/presentation/widgets/channel_list_view.dart';
import 'package:cinemuse_app/features/live_tv/presentation/widgets/channel_list_panel.dart';
import 'package:cinemuse_app/features/live_tv/presentation/widgets/number_input_osd.dart';
import 'package:cinemuse_app/features/video_player/application/player_provider.dart';
import 'package:cinemuse_app/features/video_player/domain/cast_models.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/cast_remote_view.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/custom_video_controls.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/play_pause_overlay.dart';
import 'package:cinemuse_app/features/navigation/application/nav_providers.dart';
import 'package:cinemuse_app/features/video_player/domain/player_models.dart';
import 'package:cinemuse_app/features/live_tv/presentation/live_tv_screen.dart';
import 'package:cinemuse_app/features/video_player/presentation/video_player_screen.dart';
import 'package:cinemuse_app/features/live_tv/presentation/widgets/guide/live_tv_guide_screen.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';

import '../../../helpers/app_font.dart';
import '../../../helpers/focus_helpers.dart';
import '../../../helpers/menu_helpers.dart';
import 'package:cinemuse_app/core/application/settable_notifier.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:cinemuse_app/core/application/provider_retry.dart';

/// No playlist or guide failed: the tests that replace the channels skip the
/// real loads.
const _nothingFailed = AsyncData<FailedLiveTvSources>((
  playlists: [],
  guides: [],
));

class MockLivePlayer extends Mock implements Player {}

/// A guide clock with no timer: these tests dispose their container after
/// the test's end, when a pending timer already fails it.
class _StillClock extends MinuteClockNotifier {
  @override
  DateTime build() => DateTime.now();
}

class MockLivePlayerStream extends Mock implements PlayerStream {}

class MockLivePlayerState extends Mock implements PlayerState {}

class MockLiveVideoController extends Mock implements mkv.VideoController {}

class FakeLiveVideoState extends Fake implements mkv.VideoState {
  @override
  bool isFullscreen() => false;
  @override
  String toString({DiagnosticLevel minLevel = DiagnosticLevel.info}) =>
      'FakeLiveVideoState';
}

class FakeLivePlayerController extends Notifier<AsyncValue<CinemaPlayerState>>
    implements PlayerController {
  FakeLivePlayerController();

  @override
  AsyncValue<CinemaPlayerState> build() => const AsyncValue.loading();

  @override
  Future<void> seek(Duration position) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// The small player on the Live TV tab tunes to the channel it shows.
class TuningLivePlayerController extends FakeLivePlayerController {
  @override
  Future<void> changeChannel(
    Channel channel, {
    bool isFailover = false,
  }) async {}
}

/// A small player that stays in [initial] and adds each channel it is asked
/// to tune to to [tuned].
class _CountingLivePlayerController extends FakeLivePlayerController {
  _CountingLivePlayerController(this.initial, this.tuned);

  final CinemaPlayerState initial;
  final List<String> tuned;

  @override
  AsyncValue<CinemaPlayerState> build() => AsyncValue.data(initial);

  @override
  Future<void> changeChannel(
    Channel channel, {
    bool isFailover = false,
  }) async => tuned.add(channel.name);
}

class _LivePlayerHarness {
  _LivePlayerHarness(this.initial);

  CinemaPlayerState initial;
  int buildCount = 0;
  int disposeCount = 0;
  final List<bool> stopCastingCalls = [];
  _ControllableLivePlayerController? _active;

  void setCast(CastPlayback? cast) {
    initial = initial.copyWith(cast: cast);
    _active?.emit(initial);
  }
}

class _ControllableLivePlayerController extends FakeLivePlayerController {
  _ControllableLivePlayerController(this.harness);

  final _LivePlayerHarness harness;

  @override
  AsyncValue<CinemaPlayerState> build() {
    harness.buildCount++;
    harness._active = this;
    ref.onDispose(() {
      harness.disposeCount++;
      if (identical(harness._active, this)) harness._active = null;
    });
    return AsyncValue.data(harness.initial);
  }

  void emit(CinemaPlayerState value) {
    state = AsyncValue.data(value);
  }

  @override
  Future<void> changeChannel(
    Channel channel, {
    bool isFailover = false,
  }) async {}

  @override
  Future<void> stopCasting({bool resumeLocal = true}) async {
    harness.stopCastingCalls.add(resumeLocal);
    emit(harness.initial.copyWith(cast: null));
  }
}

Channel createMockChannel({
  String name = 'Test Channel',
  int lcn = 1,
  StreamQuality quality = StreamQuality.fhd,
}) {
  return Channel(
    lcn: lcn,
    name: name,
    logo: 'https://example.com/logo.png',
    group: 'Entertainment',
    links: [
      StreamLink(url: 'https://example.com/stream.m3u8', quality: quality),
    ],
  );
}

Widget buildTestWidget({
  required Widget child,
  List<Override> overrides = const [],
  ThemeData? theme,
}) {
  return ProviderScope(
    retry: noProviderRetry,
    overrides: [
      playerControllerProvider.overrideWith2((_) => FakeLivePlayerController()),
      ...overrides,
    ],
    child: MaterialApp(
      theme: theme,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: child),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadAppFont);

  group('ChannelListTile Widget Tests', () {
    testWidgets('renders channel details correctly', (tester) async {
      final channel = createMockChannel(name: 'Rai 1 HD', lcn: 1);
      await tester.pumpWidget(
        buildTestWidget(
          child: ChannelListTile(
            channel: channel,
            isSelected: false,
            onTap: () {},
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Rai 1 HD'), findsOneWidget);
      expect(find.text('1'), findsOneWidget);
      expect(find.text('FHD'), findsOneWidget);
    });

    testWidgets('renders favorite star when isFavorite is true', (
      tester,
    ) async {
      final channel = createMockChannel();
      await tester.pumpWidget(
        buildTestWidget(
          child: ChannelListTile(
            channel: channel,
            isSelected: false,
            isFavorite: true,
            onTap: () {},
          ),
        ),
      );
      await tester.pump();

      expect(find.byIcon(Icons.star_rounded), findsOneWidget);
    });

    testWidgets('triggers onTap on tap and on Enter key when focused', (
      tester,
    ) async {
      int tapCount = 0;
      final channel = createMockChannel();
      final focusNode = FocusNode();

      await tester.pumpWidget(
        buildTestWidget(
          child: ChannelListTile(
            channel: channel,
            isSelected: false,
            focusNode: focusNode,
            autofocus: true,
            onTap: () => tapCount++,
          ),
        ),
      );
      await tester.pump();

      // Tap triggers onTap
      await tester.tap(find.text('Test Channel'));
      await tester.pump();
      expect(tapCount, 1);

      // Enter key triggers onTap
      focusNode.requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(tapCount, 2);

      focusNode.dispose();
    });

    for (final (name, isSelected, fill, border, weight) in [
      (
        'the channel playing: the selected purple in bold, under the mouse too',
        true,
        AppTheme.accentSelectedBg,
        AppTheme.accentSelectedBorder,
        FontWeight.bold,
      ),
      (
        'another channel under the mouse: the faint purple, no border',
        false,
        AppTheme.accentHoverBg,
        Colors.transparent,
        FontWeight.w500,
      ),
    ]) {
      testWidgets(name, (tester) async {
        await tester.pumpWidget(
          buildTestWidget(
            child: ChannelListTile(
              channel: createMockChannel(),
              isSelected: isSelected,
              onTap: () {},
            ),
          ),
        );
        await tester.pump();
        final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
        await mouse.addPointer(location: Offset.zero);
        addTearDown(mouse.removePointer);
        await mouse.moveTo(tester.getCenter(find.text('Test Channel')));
        await tester.pump();

        // One frame after the mouse arrives: a fade would still show the old
        // fill.
        final row = tester.widget<Container>(
          find
              .ancestor(
                of: find.text('Test Channel'),
                matching: find.byType(Container),
              )
              .first,
        );
        final decoration = row.decoration! as BoxDecoration;
        expect(decoration.color, fill);
        expect((decoration.border! as Border).top.color, border);
        expect(
          tester.widget<Text>(find.text('Test Channel')).style?.fontWeight,
          weight,
        );
      });
    }
  });

  group('ChannelListPanel Split vs Overlay Presentation Tests', () {
    testWidgets('right-click the options button: the menu opens at the '
        'pointer (REV-248)', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        buildTestWidget(
          child: const ChannelListPanel(isOverlay: false),
          overrides: [channelsProvider.overrideWith((ref) => Future.value([]))],
        ),
      );
      await tester.pump();

      final at = tester.getCenter(find.byIcon(Icons.tune_rounded));
      await rightClickAt(tester, at);
      expect(menuItems, findsWidgets);
      expectMenuAt(tester, at);
    });

    testWidgets('a search from a sport card shows in the box and picks its '
        'first channel', (tester) async {
      final rai = createMockChannel(name: 'Rai 1', lcn: 1);
      final sky = createMockChannel(name: 'Sky Sport', lcn: 2);
      await tester.pumpWidget(
        buildTestWidget(
          child: const ChannelListPanel(isOverlay: false),
          overrides: [
            channelsProvider.overrideWith((ref) => Future.value([rai, sky])),
          ],
        ),
      );
      await tester.pumpAndSettle();
      final container = ProviderScope.containerOf(
        tester.element(find.byType(ChannelListPanel)),
      );

      container.read(channelSearchQueryProvider.notifier).set('Sky Sport');
      await tester.pumpAndSettle();

      expect(find.widgetWithText(TextField, 'Sky Sport'), findsOneWidget);
      expect(find.text('Rai 1'), findsNothing);
      expect(container.read(selectedChannelProvider)?.name, 'Sky Sport');
    });

    testWidgets('renders standard split mode without overlay header', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildTestWidget(
          child: const ChannelListPanel(isOverlay: false),
          overrides: [channelsProvider.overrideWith((ref) => Future.value([]))],
        ),
      );
      await tester.pump();

      // In split mode, the overlay header with Close button is not present
      expect(find.byIcon(Icons.close_rounded), findsNothing);
    });

    testWidgets('renders overlay mode with header and Close button', (
      tester,
    ) async {
      bool closed = false;
      await tester.pumpWidget(
        buildTestWidget(
          child: ChannelListPanel(
            isOverlay: true,
            onClose: () => closed = true,
          ),
          overrides: [channelsProvider.overrideWith((ref) => Future.value([]))],
        ),
      );
      await tester.pump();

      expect(find.byIcon(Icons.close_rounded), findsOneWidget);
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pump();
      expect(closed, isTrue);
    });

    testWidgets('the Close button under the mouse: the brand purple', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildTestWidget(
          child: ChannelListPanel(isOverlay: true, onClose: () {}),
          overrides: [channelsProvider.overrideWith((ref) => Future.value([]))],
        ),
      );
      await tester.pump();
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      addTearDown(mouse.removePointer);
      await mouse.moveTo(tester.getCenter(find.byIcon(Icons.close_rounded)));
      await tester.pump();

      final button = tester.widget<Container>(
        find
            .ancestor(
              of: find.byIcon(Icons.close_rounded),
              matching: find.byType(Container),
            )
            .first,
      );
      expect(
        (button.decoration! as BoxDecoration).color,
        AppTheme.accentHoverBg,
      );
    });

    testWidgets('two categories: channels in number order, no headings '
        '(REV-279)', (tester) async {
      SharedPreferences.setMockInitialValues({
        'live_tv_selected_categories': ['Sport', 'DTT'],
      });
      // Later tests in this file expect no category.
      addTearDown(() => SharedPreferences.setMockInitialValues({}));
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        buildTestWidget(
          overrides: [
            channelsProvider.overrideWith(
              (ref) => Future.value(const [
                Channel(lcn: 1, name: 'Rai 1', logo: '', group: 'DTT'),
                Channel(lcn: 3, name: 'Sky Sport', logo: '', group: 'Sport'),
                Channel(lcn: 4, name: 'Tg24', logo: '', group: 'News'),
                Channel(lcn: 5, name: 'Canale 5', logo: '', group: 'DTT'),
                Channel(lcn: 6, name: 'Eurosport', logo: '', group: 'Sport'),
              ]),
            ),
          ],
          child: const ChannelListPanel(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Tg24'), findsNothing);
      final tops = [
        for (final name in ['Rai 1', 'Sky Sport', 'Canale 5', 'Eurosport'])
          tester.getTopLeft(find.text(name)).dy,
      ];
      // Each row right under the one before: no heading in between.
      for (var i = 1; i < tops.length; i++) {
        expect(tops[i] - tops[i - 1], 58.0);
      }
    });

    testWidgets('two categories: the drawer reopens on a far-down channel '
        '(REV-279)', (tester) async {
      SharedPreferences.setMockInitialValues({
        'live_tv_selected_categories': ['Sport', 'DTT'],
      });
      // Later tests in this file expect no category.
      addTearDown(() => SharedPreferences.setMockInitialValues({}));
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final channels = [
        for (var i = 1; i <= 60; i++)
          Channel(
            lcn: i,
            name: 'Channel $i',
            logo: '',
            group: const ['News', 'DTT', 'Sport'][i % 3],
          ),
      ];
      final container = ProviderContainer(
        retry: noProviderRetry,
        overrides: [
          playerControllerProvider.overrideWith2(
            (_) => FakeLivePlayerController(),
          ),
          channelsProvider.overrideWith((ref) => Future.value(channels)),
        ],
      );
      addTearDown(container.dispose);
      // The categories were picked earlier; the user is now on channel 59.
      container.listen(filteredChannelsProvider, (_, _) {});
      await container.read(channelsProvider.future);
      await tester.pump();
      container.read(selectedChannelProvider.notifier).select(channels[58]);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: ChannelListPanel(isOverlay: true, onClose: () {}),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Channel 59'), findsOneWidget);
      final row = tester.getRect(find.text('Channel 59'));
      expect(row.top, greaterThanOrEqualTo(0));
      expect(row.bottom, lessThanOrEqualTo(800));
      expect(isFocused(find.text('Channel 59')), isTrue);
    });
  });

  group('D-Pad Navigation Integration', () {
    testWidgets('tapping the playing channel does nothing', (tester) async {
      final channel = createMockChannel();
      final container = ProviderContainer(
        retry: noProviderRetry,
        overrides: [
          channelsProvider.overrideWith((ref) => Future.value([channel])),
        ],
      );
      addTearDown(container.dispose);

      container.read(selectedChannelProvider.notifier).select(channel);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: ChannelListPanel()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text(channel.name));
      await tester.pump();

      expect(container.read(selectedChannelProvider), same(channel));
    });

    testWidgets(
      'ArrowRight in split mode invokes livePlayerFocusActionProvider',
      (tester) async {
        final channel = createMockChannel();
        bool playerFocused = false;

        final container = ProviderContainer(
          retry: noProviderRetry,
          overrides: [
            channelsProvider.overrideWith((ref) => Future.value([channel])),
            livePlayerFocusActionProvider.overrideWith(
              () => SettableNotifier(() => playerFocused = true),
            ),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(body: ChannelListPanel(isOverlay: false)),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Focus the channel tile
        final tileFinder = find.byType(ChannelListTile);
        await tester.tap(tileFinder);
        await tester.pump();

        // Send ArrowRight
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pump();

        expect(playerFocused, isTrue);
      },
    );

    testWidgets('the menu key on a channel adds it to favourites (REV-134)', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        buildTestWidget(
          overrides: [
            channelsProvider.overrideWith(
              (ref) => Future.value([createMockChannel()]),
            ),
          ],
          child: const ChannelListPanel(isOverlay: false),
        ),
      );
      await tester.pumpAndSettle();

      await tabTo(tester, find.text('Test Channel'));
      await tester.sendKeyEvent(LogicalKeyboardKey.contextMenu);
      await tester.pump();

      expect(find.text('Added to favorites'), findsOneWidget);
    });

    testWidgets('phone: Right from a channel focuses the small player, '
        'Enter opens the big one (REV-135)', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        buildTestWidget(
          overrides: [
            channelsProvider.overrideWith(
              (ref) => Future.value([createMockChannel()]),
            ),
          ],
          // Another tab is active, so the small player shows its
          // placeholder instead of playing.
          child: const LiveTvScreen(),
        ),
      );
      await tester.pumpAndSettle();

      await tabTo(tester, find.text('Test Channel'));
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      expect(
        isFocused(find.text('Select a channel to start watching')),
        isTrue,
      );

      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(VideoPlayerScreen), findsOneWidget);
    });

    // REV-132: after expanding the player on a phone, a wider window
    // showed Live TV in a full-window mode with no navbar.
    testWidgets('phone: expand the mini-player, Back, widen: the guide on '
        'the Live TV tab', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      // The small player's spinner never stops: no pumpAndSettle.
      Future<void> wait(WidgetTester tester) async {
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
      }

      final container = ProviderContainer(
        retry: noProviderRetry,
        overrides: [
          playerControllerProvider.overrideWith2(
            (_) => TuningLivePlayerController(),
          ),
          channelsProvider.overrideWith(
            (ref) => Future.value([createMockChannel()]),
          ),
          epgDataProvider.overrideWith((ref) => Future.value({})),
          navIndexProvider.overrideWith(() => SettableNotifier(NavTab.liveTv)),
          failedLiveTvSourcesProvider.overrideWithValue(_nothingFailed),
          minuteClockProvider.overrideWith(_StillClock.new),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            // The app's font and theme: the guide's top bar is measured.
            theme: AppTheme.darkTheme,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const Scaffold(body: LiveTvScreen()),
          ),
        ),
      );
      await wait(tester);

      // Focus the mini-player and press Enter to open the big player.
      await tabTo(tester, find.text('Test Channel'));
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await wait(tester);
      expect(find.byType(VideoPlayerScreen), findsOneWidget);

      await tester.binding.handlePopRoute();
      await wait(tester);
      expect(find.byType(VideoPlayerScreen), findsNothing);

      tester.view.physicalSize = const Size(1280, 800);
      await wait(tester);
      expect(find.byType(LiveTvGuideScreen), findsOneWidget);
      expect(container.read(navIndexProvider), NavTab.liveTv);
    });

    testWidgets(
      'phone: starting Cast from the mini-player opens CastRemoteView on the '
      'shared session; going back stops Cast and resumes local',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        tester.view.physicalSize = const Size(400, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final channel = createMockChannel(name: 'Rai 1', lcn: 1);
        final harness = _LivePlayerHarness(
          CinemaPlayerState(
            controller: MockLiveVideoController(),
            availableStreams: const [],
            currentStream: null,
            title: 'Rai 1',
            isResolving: false,
            isLive: true,
            live: LivePlayback(channel: channel),
          ),
        );
        final container = ProviderContainer(
          retry: noProviderRetry,
          overrides: [
            playerControllerProvider.overrideWith2(
              (_) => _ControllableLivePlayerController(harness),
            ),
            channelsProvider.overrideWith((ref) async => [channel]),
            epgDataProvider.overrideWith((ref) => Future.value({})),
            navIndexProvider.overrideWith(
              () => SettableNotifier(NavTab.liveTv),
            ),
            failedLiveTvSourcesProvider.overrideWithValue(_nothingFailed),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: AppTheme.darkTheme,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const Scaffold(body: LiveTvScreen()),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        expect(harness.buildCount, 1);
        expect(harness.disposeCount, 0);

        harness.setCast(
          const CastPlayback(
            device: CastDeviceInfo(
              id: 'dev-1',
              name: 'Bedroom TV',
              host: '192.168.1.17',
            ),
            isPlaying: true,
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        expect(find.byType(VideoPlayerScreen), findsOneWidget);
        expect(find.byType(CastRemoteView), findsOneWidget);
        expect(harness.buildCount, 1);
        expect(harness.disposeCount, 0);

        await tester.binding.handlePopRoute();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        expect(find.byType(VideoPlayerScreen), findsNothing);
        expect(harness.stopCastingCalls, [true]);
        expect(harness.buildCount, 1);
        expect(harness.disposeCount, 0);
      },
    );

    testWidgets(
      'phone: expanding without Cast shares the session and Back does not call '
      'stopCasting',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        tester.view.physicalSize = const Size(400, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final channel = createMockChannel(name: 'Rai 1', lcn: 1);
        final harness = _LivePlayerHarness(
          CinemaPlayerState(
            controller: MockLiveVideoController(),
            availableStreams: const [],
            currentStream: null,
            title: 'Rai 1',
            isResolving: true,
            isLive: true,
            live: LivePlayback(channel: channel),
          ),
        );
        final container = ProviderContainer(
          retry: noProviderRetry,
          overrides: [
            playerControllerProvider.overrideWith2(
              (_) => _ControllableLivePlayerController(harness),
            ),
            channelsProvider.overrideWith((ref) async => [channel]),
            epgDataProvider.overrideWith((ref) => Future.value({})),
            navIndexProvider.overrideWith(
              () => SettableNotifier(NavTab.liveTv),
            ),
            failedLiveTvSourcesProvider.overrideWithValue(_nothingFailed),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: AppTheme.darkTheme,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const Scaffold(body: LiveTvScreen()),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        await tabTo(tester, find.text('Rai 1'));
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        expect(find.byType(VideoPlayerScreen), findsOneWidget);
        expect(harness.buildCount, 1);
        expect(harness.disposeCount, 0);

        await tester.binding.handlePopRoute();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        expect(find.byType(VideoPlayerScreen), findsNothing);
        expect(harness.stopCastingCalls, isEmpty);
        expect(harness.buildCount, 1);
        expect(harness.disposeCount, 0);
      },
    );

    testWidgets('phone: playlist off stops the channel, back on picks the '
        'first one again (REV-271)', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      Future<void> wait(WidgetTester tester) async {
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
      }

      final first = createMockChannel(name: 'First', lcn: 1);
      final second = createMockChannel(name: 'Second', lcn: 2);
      // The playlist's channels; empty = the playlist is off.
      final shown =
          NotifierProvider<SettableNotifier<List<Channel>>, List<Channel>>(
            () => SettableNotifier([first, second]),
          );
      final container = ProviderContainer(
        retry: noProviderRetry,
        overrides: [
          playerControllerProvider.overrideWith2(
            (_) => TuningLivePlayerController(),
          ),
          channelsProvider.overrideWith((ref) async => ref.watch(shown)),
          epgDataProvider.overrideWith((ref) => Future.value({})),
          navIndexProvider.overrideWith(() => SettableNotifier(NavTab.liveTv)),
          failedLiveTvSourcesProvider.overrideWithValue(_nothingFailed),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const Scaffold(body: LiveTvScreen()),
          ),
        ),
      );
      await wait(tester);
      container.read(selectedChannelProvider.notifier).select(second);
      await wait(tester);
      expect(find.text('Select a channel to start watching'), findsNothing);

      container.read(shown.notifier).state = [];
      await wait(tester);
      expect(container.read(selectedChannelProvider), isNull);
      expect(find.text('Select a channel to start watching'), findsOneWidget);

      container.read(shown.notifier).state = [first, second];
      await wait(tester);
      expect(container.read(selectedChannelProvider), first);
      expect(find.text('Select a channel to start watching'), findsNothing);
    });

    for (final error in [null, 'Stream unavailable']) {
      testWidgets('phone: the small player starts the channel when it is '
          'idle, never again once it gave up on it (error: $error)', (
        tester,
      ) async {
        SharedPreferences.setMockInitialValues({});
        tester.view.physicalSize = const Size(400, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);
        final channel = createMockChannel(name: 'Rai 1', lcn: 1);
        final idle = CinemaPlayerState(
          controller: MockLiveVideoController(),
          availableStreams: const [],
          currentStream: null,
          title: 'Rai 1',
          isResolving: false,
          isLive: true,
          error: error,
        );
        final tuned = <String>[];
        final container = ProviderContainer(
          retry: noProviderRetry,
          overrides: [
            playerControllerProvider.overrideWith2(
              (_) => _CountingLivePlayerController(idle, tuned),
            ),
            channelsProvider.overrideWith((ref) async => [channel]),
            epgDataProvider.overrideWith((ref) => Future.value({})),
            navIndexProvider.overrideWith(
              () => SettableNotifier(NavTab.liveTv),
            ),
            failedLiveTvSourcesProvider.overrideWithValue(_nothingFailed),
          ],
        );
        addTearDown(container.dispose);
        // Already the channel on: the player's state is about it.
        container.read(selectedChannelProvider.notifier).select(channel);
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const Scaffold(body: LiveTvScreen()),
            ),
          ),
        );
        for (var i = 0; i < 5; i++) {
          await tester.pump(const Duration(seconds: 1));
        }

        expect(tuned, error == null ? isNotEmpty : isEmpty);
      });
    }

    testWidgets('phone: typing a far channel number scrolls the list to it '
        '(REV-139)', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final container = ProviderContainer(
        retry: noProviderRetry,
        overrides: [
          playerControllerProvider.overrideWith2(
            (_) => TuningLivePlayerController(),
          ),
          channelsProvider.overrideWith(
            (ref) async => [
              for (var i = 1; i <= 60; i++)
                createMockChannel(name: 'Channel $i', lcn: i),
            ],
          ),
          epgDataProvider.overrideWith((ref) => Future.value({})),
          navIndexProvider.overrideWith(() => SettableNotifier(NavTab.liveTv)),
          failedLiveTvSourcesProvider.overrideWithValue(_nothingFailed),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const Scaffold(body: LiveTvScreen()),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Channel 50'), findsNothing);

      await tabTo(tester, find.text('Channel 1'));
      await tester.sendKeyEvent(LogicalKeyboardKey.digit5);
      await tester.sendKeyEvent(LogicalKeyboardKey.digit0);
      // The number tunes by itself after 1.5 s.
      await tester.pump(const Duration(milliseconds: 1600));
      await tester.pump(const Duration(seconds: 1));

      expect(container.read(selectedChannelProvider)?.lcn, 50);
      expect(find.text('Channel 50'), findsOneWidget);
      final row = tester.getRect(find.text('Channel 50'));
      expect(row.top, greaterThanOrEqualTo(0));
      expect(row.bottom, lessThanOrEqualTo(800));
    });

    testWidgets('guide: the number shows while it is typed, then its channel '
        'opens', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final container = ProviderContainer(
        retry: noProviderRetry,
        overrides: [
          playerControllerProvider.overrideWith2(
            (_) => TuningLivePlayerController(),
          ),
          channelsProvider.overrideWith(
            (ref) async => [
              createMockChannel(name: 'Rai 1', lcn: 1),
              createMockChannel(name: 'Channel 50', lcn: 50),
            ],
          ),
          epgDataProvider.overrideWith((ref) => Future.value({})),
          navIndexProvider.overrideWith(() => SettableNotifier(NavTab.liveTv)),
          failedLiveTvSourcesProvider.overrideWithValue(_nothingFailed),
          minuteClockProvider.overrideWith(_StillClock.new),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            // The app's font and theme: the guide's top bar is measured.
            theme: AppTheme.darkTheme,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const Scaffold(body: LiveTvScreen()),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(LiveTvGuideScreen), findsOneWidget);

      await tabTo(tester, find.text('Rai 1'));
      await tester.sendKeyEvent(LogicalKeyboardKey.digit5);
      await tester.sendKeyEvent(LogicalKeyboardKey.digit0);
      await tester.pump();
      final typed = find.descendant(
        of: find.byType(NumberInputOsd),
        matching: find.text('50'),
      );
      expect(typed, findsOneWidget);

      // The number tunes by itself after 1.5 s.
      await tester.pump(const Duration(milliseconds: 1600));
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(VideoPlayerScreen), findsOneWidget);
      expect(container.read(selectedChannelProvider)?.lcn, 50);
      expect(typed, findsNothing);
    });

    testWidgets('ArrowLeft in overlay mode stays in the list', (tester) async {
      final channel = createMockChannel();
      bool overlayClosed = false;

      final container = ProviderContainer(
        retry: noProviderRetry,
        overrides: [
          channelsProvider.overrideWith((ref) => Future.value([channel])),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: ChannelListPanel(
                isOverlay: true,
                onClose: () => overlayClosed = true,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final tileFinder = find.byType(ChannelListTile);
      await tester.tap(tileFinder);
      await tester.pump();

      // The list is at the screen's left edge: Left goes nowhere.
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pump();

      expect(overlayClosed, isFalse);
      expect(isFocused(find.text('Test Channel')), isTrue);
    });

    testWidgets('ArrowRight in overlay mode invokes onClose', (tester) async {
      final channel = createMockChannel();
      bool overlayClosed = false;

      final container = ProviderContainer(
        retry: noProviderRetry,
        overrides: [
          channelsProvider.overrideWith((ref) => Future.value([channel])),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: ChannelListPanel(
                isOverlay: true,
                onClose: () => overlayClosed = true,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final tileFinder = find.byType(ChannelListTile);
      await tester.tap(tileFinder);
      await tester.pump();

      // Send ArrowRight in overlay mode
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();

      expect(overlayClosed, isTrue);
    });

    group('drawer: Page up and Page down', () {
      Finder tile(int n) => find.descendant(
        of: find.byType(ChannelListTile),
        matching: find.text('Channel $n'),
      );

      Future<int> pumpDrawer(WidgetTester tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          buildTestWidget(
            overrides: [
              channelsProvider.overrideWith(
                (ref) => Future.value([
                  for (var i = 1; i <= 60; i++)
                    createMockChannel(lcn: i, name: 'Channel $i'),
                ]),
              ),
            ],
            child: ChannelListPanel(isOverlay: true, onClose: () {}),
          ),
        );
        await tester.pumpAndSettle();
        Focus.of(tester.element(tile(1))).requestFocus();
        await tester.pumpAndSettle();
        final viewport = tester
            .state<ScrollableState>(
              find.descendant(
                of: find.byType(ChannelListView),
                matching: find.byType(Scrollable),
              ),
            )
            .position
            .viewportDimension;
        return (viewport / 58).floor();
      }

      Future<void> press(WidgetTester tester, LogicalKeyboardKey key) async {
        await tester.sendKeyEvent(key);
        await tester.pumpAndSettle();
      }

      testWidgets('one screen of channels down, then back up', (tester) async {
        final rows = await pumpDrawer(tester);
        expect(rows, greaterThan(1));

        await press(tester, LogicalKeyboardKey.pageDown);
        expect(isFocused(tile(1 + rows)), isTrue);

        await press(tester, LogicalKeyboardKey.pageUp);
        expect(isFocused(tile(1)), isTrue);
      });

      testWidgets('a held key turns one page only', (tester) async {
        final rows = await pumpDrawer(tester);

        await tester.sendKeyDownEvent(LogicalKeyboardKey.pageDown);
        for (var i = 0; i < 10; i++) {
          await tester.sendKeyRepeatEvent(LogicalKeyboardKey.pageDown);
        }
        await tester.sendKeyUpEvent(LogicalKeyboardKey.pageDown);
        await tester.pumpAndSettle();

        expect(isFocused(tile(1 + rows)), isTrue);
      });

      testWidgets('the ends: the first and the last channel', (tester) async {
        await pumpDrawer(tester);
        await press(tester, LogicalKeyboardKey.pageUp);
        expect(isFocused(tile(1)), isTrue);

        for (var i = 0; i < 10; i++) {
          await press(tester, LogicalKeyboardKey.pageDown);
        }
        expect(isFocused(tile(60)), isTrue);
      });
    });

    testWidgets('drawer: Up into the search box turns its border accent '
        '(REV-139)', (tester) async {
      await tester.pumpWidget(
        buildTestWidget(
          overrides: [
            channelsProvider.overrideWith(
              (ref) => Future.value([createMockChannel()]),
            ),
          ],
          child: ChannelListPanel(isOverlay: true, onClose: () {}),
        ),
      );
      await tester.pumpAndSettle();

      // The look is the check here, so read the search box's border.
      Color borderColor() {
        final box = tester.widget<Container>(
          find
              .ancestor(
                of: find.byType(TextField),
                matching: find.byWidgetPredicate(
                  (w) => w is Container && w.decoration is BoxDecoration,
                ),
              )
              .first,
        );
        return ((box.decoration! as BoxDecoration).border! as Border).top.color;
      }

      expect(borderColor(), isNot(AppTheme.accent));
      await tabTo(tester, find.text('Test Channel'));
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pump();

      // The box, not the text inside it: typing starts only with Enter.
      expect(isFocused(find.byType(TextField)), isTrue);
      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.focusNode!.hasFocus, isFalse);
      expect(borderColor(), AppTheme.accent);
    });
  });

  group('LiveVideoControls TV UI', () {
    late MockLivePlayer mockPlayer;
    late MockLivePlayerStream mockStream;
    late MockLivePlayerState mockState;
    late MockLiveVideoController mockController;
    late StreamController<bool> playingStreamController;
    late StreamController<Duration> positionStreamController;

    setUp(() {
      mockPlayer = MockLivePlayer();
      mockStream = MockLivePlayerStream();
      mockState = MockLivePlayerState();
      mockController = MockLiveVideoController();
      playingStreamController = StreamController<bool>.broadcast();
      positionStreamController = StreamController<Duration>.broadcast();

      when(() => mockPlayer.stream).thenReturn(mockStream);
      when(() => mockPlayer.state).thenReturn(mockState);
      when(
        () => mockStream.playing,
      ).thenAnswer((_) => playingStreamController.stream);
      when(
        () => mockStream.position,
      ).thenAnswer((_) => positionStreamController.stream);
      when(() => mockStream.buffering).thenAnswer((_) => const Stream.empty());
      when(() => mockState.playing).thenReturn(true);
      when(() => mockState.buffering).thenReturn(false);
      when(() => mockState.position).thenReturn(const Duration(seconds: 100));
      when(() => mockState.duration).thenReturn(const Duration(seconds: 120));
      when(() => mockState.volume).thenReturn(100.0);
      when(() => mockStream.volume).thenAnswer((_) => const Stream.empty());
      when(() => mockController.player).thenReturn(mockPlayer);
      PlatformInfo.setTvForTesting(true);
    });

    tearDown(() {
      PlatformInfo.setTvForTesting(null);
      playingStreamController.close();
      positionStreamController.close();
    });

    CinemaPlayerState createTestPlayerState() {
      return CinemaPlayerState(
        controller: mockController,
        availableStreams: const [],
        currentStream: null,
        title: 'Test Live Channel',
      );
    }

    testWidgets('renders the live TV buttons', (tester) async {
      final channel = createMockChannel();
      final playerState = createTestPlayerState();

      await tester.pumpWidget(
        buildTestWidget(
          child: CustomVideoControls(
            playerState: playerState,
            channel: channel,
            videoState: FakeLiveVideoState(),
            params: const PlayerParams('livetv_session', 'livetv'),
            isLive: true,
            onSettingsPressed: (_) async {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Live TV buttons: Back replaces Stop.
      expect(find.byIcon(Icons.skip_previous_rounded), findsOneWidget);
      expect(find.byIcon(Icons.stop_rounded), findsNothing);
      expect(find.byIcon(Icons.close_rounded), findsNothing);
      expect(find.byIcon(Icons.skip_next_rounded), findsOneWidget);
      expect(find.byIcon(Icons.high_quality_rounded), findsOneWidget);
      expect(find.byIcon(Icons.fullscreen_rounded), findsNothing);
      expect(find.byType(Slider), findsOneWidget);
      expect(find.text('Test Channel'), findsOneWidget);
      expect(find.text('LIVE'), findsWidgets);
    });

    testWidgets('shows settings only as the Source button in the bottom row', (
      tester,
    ) async {
      final channel = createMockChannel();
      final playerState = createTestPlayerState();

      await tester.pumpWidget(
        buildTestWidget(
          child: CustomVideoControls(
            playerState: playerState,
            channel: channel,
            videoState: FakeLiveVideoState(),
            params: const PlayerParams('livetv_session', 'livetv'),
            isLive: true,
            onSettingsPressed: (_) async {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      // No settings cog in the top bar
      expect(find.byIcon(Icons.settings), findsNothing);
      // Source IS in bottom TV row; live TV has no tracks to pick (REV-333).
      expect(find.byTooltip('Source'), findsOneWidget);
      expect(find.byTooltip('Audio & subtitles'), findsNothing);
    });

    testWidgets(
      'mini-player tap toggles overlay and fullscreen calls onExpand (REV-156)',
      (tester) async {
        var expands = 0;
        await tester.pumpWidget(
          buildTestWidget(
            child: CustomVideoControls(
              playerState: createTestPlayerState(),
              channel: createMockChannel(),
              videoState: FakeLiveVideoState(),
              params: const PlayerParams('livetv_session', 'livetv'),
              isLive: true,
              isMiniPlayer: true,
              onSettingsPressed: (_) async {},
              onExpand: () => expands++,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final box = tester.getRect(find.byType(CustomVideoControls));
        await tester.tapAt(Offset(box.left + 20, box.center.dy));
        await tester.pump(kDoubleTapTimeout);
        await tester.pumpAndSettle();

        expect(expands, 0);
        expect(find.byTooltip('Fullscreen').hitTestable(), findsNothing);
        verifyNever(() => mockPlayer.pause());

        await tester.tapAt(Offset(box.left + 20, box.center.dy));
        await tester.pump(kDoubleTapTimeout);
        await tester.pumpAndSettle();

        expect(find.byTooltip('Fullscreen').hitTestable(), findsOneWidget);
        await tester.tap(find.byTooltip('Fullscreen'));
        await tester.pump();
        expect(expands, 1);
      },
    );

    testWidgets('the channel list button opens the drawer (REV-160)', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildTestWidget(
          overrides: [channelsProvider.overrideWith((ref) => Future.value([]))],
          child: CustomVideoControls(
            playerState: createTestPlayerState(),
            channel: createMockChannel(),
            videoState: FakeLiveVideoState(),
            params: const PlayerParams('livetv_session', 'livetv'),
            isLive: true,
            onSettingsPressed: (_) async {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.view_list_rounded), findsOneWidget);
      // Right of the channel buttons.
      expect(
        tester.getCenter(find.byIcon(Icons.view_list_rounded)).dx,
        greaterThan(tester.getCenter(find.byIcon(Icons.skip_next_rounded)).dx),
      );
      await tester.tap(find.byIcon(Icons.view_list_rounded));
      await tester.pump(kDoubleTapTimeout);

      final container = ProviderScope.containerOf(
        tester.element(find.byType(CustomVideoControls)),
      );
      expect(container.read(liveTvChannelOverlayProvider), isTrue);
    });

    testWidgets('the channel list button works by keys and picks a channel '
        '(REV-160)', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(1280, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final playing = createMockChannel();
      final other = createMockChannel(name: 'Other Channel', lcn: 2);
      await tester.pumpWidget(
        buildTestWidget(
          overrides: [
            channelsProvider.overrideWith(
              (ref) => Future.value([playing, other]),
            ),
          ],
          child: CustomVideoControls(
            playerState: createTestPlayerState(),
            channel: playing,
            videoState: FakeLiveVideoState(),
            params: const PlayerParams('livetv_session', 'livetv'),
            isLive: true,
            onSettingsPressed: (_) async {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      final container = ProviderScope.containerOf(
        tester.element(find.byType(CustomVideoControls)),
      );
      // The big player selects the channel it opens with.
      container.read(selectedChannelProvider.notifier).select(playing);

      await tabTo(tester, find.byIcon(Icons.view_list_rounded));
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(isFocused(find.text('Test Channel')), isTrue);

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      expect(isFocused(find.text('Other Channel')), isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();

      // The big player plays whatever channel is selected.
      expect(container.read(selectedChannelProvider), same(other));
    });

    testWidgets('the channel list: Left stays, Up from the search box '
        'reaches ×, and closing it puts the focus back on its button', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(1280, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final playing = createMockChannel();
      await tester.pumpWidget(
        buildTestWidget(
          overrides: [
            channelsProvider.overrideWith((ref) => Future.value([playing])),
          ],
          child: CustomVideoControls(
            playerState: createTestPlayerState(),
            channel: playing,
            videoState: FakeLiveVideoState(),
            params: const PlayerParams('livetv_session', 'livetv'),
            isLive: true,
            onSettingsPressed: (_) async {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      final container = ProviderScope.containerOf(
        tester.element(find.byType(CustomVideoControls)),
      );
      container.read(selectedChannelProvider.notifier).select(playing);
      final listButton = find.byIcon(Icons.view_list_rounded);
      Future<void> press(LogicalKeyboardKey key) async {
        await tester.sendKeyEvent(key);
        await tester.pumpAndSettle();
      }

      await tabTo(tester, listButton);
      await press(LogicalKeyboardKey.enter);
      expect(isFocused(find.text('Test Channel')), isTrue);

      await press(LogicalKeyboardKey.arrowLeft);
      expect(container.read(liveTvChannelOverlayProvider), isTrue);
      expect(isFocused(find.text('Test Channel')), isTrue);

      await press(LogicalKeyboardKey.arrowUp);
      expect(isFocused(find.byType(TextField)), isTrue);
      await press(LogicalKeyboardKey.arrowLeft);
      expect(container.read(liveTvChannelOverlayProvider), isTrue);
      await press(LogicalKeyboardKey.arrowUp);
      expect(isFocused(find.byIcon(Icons.close_rounded)), isTrue);
      await press(LogicalKeyboardKey.enter);
      expect(container.read(liveTvChannelOverlayProvider), isFalse);
      expect(isFocused(listButton), isTrue);

      // Right from a channel closes it the same way.
      await press(LogicalKeyboardKey.enter);
      await press(LogicalKeyboardKey.arrowRight);
      expect(container.read(liveTvChannelOverlayProvider), isFalse);
      expect(isFocused(listButton), isTrue);
    });

    testWidgets(
      'the mini-player uses the compact live overlay without overflow (REV-160)',
      (tester) async {
        tester.view.physicalSize = const Size(336, 189);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          buildTestWidget(
            child: CustomVideoControls(
              playerState: createTestPlayerState(),
              channel: createMockChannel(),
              videoState: FakeLiveVideoState(),
              params: const PlayerParams('livetv_session', 'livetv'),
              isLive: true,
              isMiniPlayer: true,
              onSettingsPressed: (_) async {},
              onExpand: () {},
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byIcon(Icons.view_list_rounded), findsNothing);
        expect(find.byIcon(Icons.stop_rounded), findsNothing);
        expect(find.byType(Slider), findsNothing);
        expect(
          find.descendant(
            of: find.byType(PlayPauseOverlay),
            matching: find.byIcon(Icons.pause_rounded),
          ),
          findsOneWidget,
        );
        expect(find.byIcon(Icons.skip_previous_rounded), findsOneWidget);
        expect(find.byIcon(Icons.skip_next_rounded), findsOneWidget);
        expect(find.byIcon(Icons.high_quality_rounded), findsOneWidget);
        expect(find.byIcon(Icons.fullscreen_rounded), findsOneWidget);
      },
    );
  });

  group('Channel Guide Browser & VideoPlayerScreen Navigation Tests', () {
    testWidgets('tapping a channel selects it', (tester) async {
      final channel = createMockChannel(name: 'Canale 5 HD', lcn: 5);

      await tester.pumpWidget(
        buildTestWidget(
          overrides: [
            channelsProvider.overrideWith((ref) => Future.value([channel])),
          ],
          child: const ChannelListPanel(isOverlay: false),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Canale 5 HD'));
      await tester.pump();

      final container = ProviderScope.containerOf(
        tester.element(find.byType(ChannelListPanel)),
      );
      final selectedChannel = container.read(selectedChannelProvider);
      expect(selectedChannel?.uniqueId, equals(channel.uniqueId));
    });

    testWidgets(
      'renders empty state with Manage Playlists button when no channels exist',
      (tester) async {
        await tester.pumpWidget(
          buildTestWidget(
            overrides: [
              channelsProvider.overrideWith((ref) => Future.value([])),
            ],
            child: const ChannelListPanel(isOverlay: false),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byIcon(Icons.tv_off_rounded), findsOneWidget);
        expect(find.byIcon(Icons.playlist_add_rounded), findsOneWidget);
        expect(find.text('Manage Playlists'), findsOneWidget);
      },
    );

    // REV-20: below 600 px a small player over the channel list, from 600 px
    // the guide.
    for (final (width, isPhone) in const [(599.0, true), (600.0, false)]) {
      testWidgets('${width}px: ${isPhone ? 'small player + list' : 'guide'}', (
        tester,
      ) async {
        SharedPreferences.setMockInitialValues({});
        tester.view.physicalSize = Size(width, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          buildTestWidget(
            overrides: [
              channelsProvider.overrideWith(
                (ref) => Future.value([createMockChannel()]),
              ),
              epgDataProvider.overrideWith((ref) => Future.value({})),
            ],
            // The app's font and theme: the guide's top bar is measured.
            theme: AppTheme.darkTheme,
            // Another tab is active, so the small player shows its
            // placeholder instead of playing.
            child: const LiveTvScreen(),
          ),
        );
        await tester.pumpAndSettle();

        final phoneOnly = isPhone ? findsOneWidget : findsNothing;
        expect(find.text('Select a channel to start watching'), phoneOnly);
        expect(find.byType(ChannelListPanel), phoneOnly);
        expect(
          find.byType(LiveTvGuideScreen),
          isPhone ? findsNothing : findsOneWidget,
        );
      });
    }
  });

  group('Top Navbar to LiveTvScreen Navigation Integration', () {
    testWidgets(
      'pageContentFocusActionsProvider[2] focuses LiveTvGuideScreen from navbar',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 720);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final channel = createMockChannel(name: 'Rai 1 HD', lcn: 1);
        final container = ProviderContainer(
          retry: noProviderRetry,
          overrides: [
            channelsProvider.overrideWith((ref) => Future.value([channel])),
            epgDataProvider.overrideWith((ref) => Future.value({})),
            minuteClockProvider.overrideWith(_StillClock.new),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(body: LiveTvScreen()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Retrieve registered action for Live TV tab (index 2)
        final actions = container.read(pageContentFocusActionsProvider);
        expect(actions[2], isNotNull);

        // Invoke action (as AppNavbar does on ArrowDown)
        actions[2]!();
        await tester.pumpAndSettle();

        // On the search box, with no keyboard.
        expect(find.byType(LiveTvGuideScreen), findsOneWidget);
        expect(isFocused(find.byType(TextField)), isTrue);
        expect(tester.testTextInput.isVisible, isFalse);
      },
    );

    testWidgets('ArrowUp on the search box invokes '
        'topNavbarFocusActionProvider', (tester) async {
      final channel = createMockChannel(name: 'Rai 1 HD', lcn: 1);
      bool navbarFocused = false;

      final focusNode = FocusNode();
      addTearDown(focusNode.dispose);

      final container = ProviderContainer(
        retry: noProviderRetry,
        overrides: [
          channelsProvider.overrideWith((ref) => Future.value([channel])),
          epgDataProvider.overrideWith((ref) => Future.value({})),
          minuteClockProvider.overrideWith(_StillClock.new),
        ],
      );
      addTearDown(container.dispose);

      container.read(topNavbarFocusActionProvider.notifier).set(() {
        navbarFocused = true;
      });

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: LiveTvGuideScreen(focusNode: focusNode)),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // The guide is entered on the search box.
      focusNode.requestFocus();
      await tester.pump();
      expect(focusNode.hasFocus, isTrue);

      // Send ArrowUp key
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pump();

      // Top navbar focus action should have been triggered
      expect(navbarFocused, isTrue);
    });

    testWidgets('opening Live TV says which playlists and guides failed, '
        'once per visit; Show opens the playlists', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final container = ProviderContainer(
        retry: noProviderRetry,
        overrides: [
          channelsProvider.overrideWith(
            (ref) => Future.value([createMockChannel()]),
          ),
          epgDataProvider.overrideWith((ref) => Future.value({})),
          navIndexProvider.overrideWith(() => SettableNotifier(NavTab.home)),
          minuteClockProvider.overrideWith(_StillClock.new),
          failedLiveTvSourcesProvider.overrideWithValue(
            const AsyncData((
              playlists: ['My IPTV'],
              guides: ['Cinemuse IPTV'],
            )),
          ),
          // The sheet's rows: the real ones read the Supabase URL from `.env`.
          playlistFailuresProvider.overrideWithValue(const {}),
          guideFailuresProvider.overrideWithValue(const {}),
          cinemuseGuideUrlProvider.overrideWithValue('https://example.com/epg'),
          cinemusePlaylistUrlProvider.overrideWithValue(
            'https://example.com/cinemuse.m3u',
          ),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const Scaffold(body: LiveTvScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      const message = "Couldn't load: My IPTV (playlist), Cinemuse IPTV (EPG)";
      final navIndex = container.read(navIndexProvider.notifier);

      // Built behind the Home tab: it says nothing yet.
      expect(find.text(message), findsNothing);

      navIndex.set(NavTab.liveTv);
      await tester.pumpAndSettle();
      expect(find.text(message), findsOneWidget);

      // It goes after a while, and stays gone for the rest of the visit.
      await tester.pump(const Duration(seconds: 7));
      await tester.pumpAndSettle();
      container.read(selectedChannelProvider.notifier).select(null);
      await tester.pumpAndSettle();
      expect(find.text(message), findsNothing);

      // The next visit says it again.
      navIndex.set(NavTab.home);
      await tester.pumpAndSettle();
      navIndex.set(NavTab.liveTv);
      await tester.pumpAndSettle();
      expect(find.text(message), findsOneWidget);

      await tester.tap(find.text('Show'));
      await tester.pumpAndSettle();
      expect(find.text('Add URL'), findsNWidgets(2));
    });
  });
}
