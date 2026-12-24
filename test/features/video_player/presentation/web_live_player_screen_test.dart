import 'package:cinemuse_app/core/application/provider_retry.dart';
import 'package:cinemuse_app/core/error/app_failure.dart';
import 'package:cinemuse_app/core/utils/platform_info.dart';
import 'package:cinemuse_app/features/live_tv/application/live_tv_providers.dart';
import 'package:cinemuse_app/features/live_tv/data/live_link_resolver.dart';
import 'package:cinemuse_app/features/live_tv/domain/channel_model.dart';
import 'package:cinemuse_app/features/live_tv/domain/epg_program.dart';
import 'package:cinemuse_app/features/live_tv/domain/stream_link.dart';
import 'package:cinemuse_app/features/live_tv/presentation/live_tv_screen.dart';
import 'package:cinemuse_app/features/live_tv/presentation/widgets/channel_list_panel.dart';
import 'package:cinemuse_app/features/navigation/application/nav_providers.dart';
import 'package:cinemuse_app/features/video_player/application/cast_providers.dart';
import 'package:cinemuse_app/features/video_player/application/player_provider.dart';
import 'package:cinemuse_app/features/video_player/application/web_live_controller.dart';
import 'package:cinemuse_app/features/video_player/domain/web_hls_models.dart';
import 'package:cinemuse_app/features/video_player/presentation/video_player_screen.dart';
import 'package:cinemuse_app/features/video_player/presentation/web_live_player_screen.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/web_live_player.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:cinemuse_app/l10n/app_localizations_en.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Resolver extends LiveLinkResolver {
  @override
  Future<String> resolve(String url, String? ask) async => url;
}

class _Video implements WebHlsController {
  int backToLive = 0;
  int playPause = 0;

  @override
  void seekToLive() => backToLive++;

  @override
  void togglePlayPause() => playPause++;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  final l10n = AppLocalizationsEn();
  final channels = [
    for (final (lcn, name) in [(1, 'Rai 1'), (2, 'Rai 2'), (5, 'Canale 5')])
      Channel(
        lcn: lcn,
        name: name,
        logo: '',
        links: [
          for (final source in ['Main', 'Backup'])
            StreamLink(
              url: 'https://tv.example/$lcn/$source',
              provider: source,
            ),
        ],
      ),
  ];

  late _Video video;
  late ValueChanged<WebPlaybackSnapshot> report;
  late ProviderContainer container;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    PlatformInfo.setWebForTesting(true);
    video = _Video();
  });
  tearDown(() => PlatformInfo.setWebForTesting(null));

  Widget fakeVideo(
    WebLiveState state,
    ValueChanged<WebHlsController> onReady,
    ValueChanged<WebPlaybackSnapshot> onSnapshot,
    ValueChanged<WebPlaybackEvent> onEvent,
    ValueChanged<AppFailure> onError,
  ) {
    report = onSnapshot;
    return _FakeVideo(video: video, onReady: onReady);
  }

  Future<void> pump(WidgetTester tester, Widget home, {Size? size}) async {
    tester.view.physicalSize = size ?? const Size(1280, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    container = ProviderContainer(
      retry: noProviderRetry,
      overrides: [
        channelsProvider.overrideWith((_) async => channels),
        epgDataProvider.overrideWith(
          (_) async => const <String, List<EpgProgram>>{},
        ),
        failedLiveTvSourcesProvider.overrideWithValue(
          const AsyncData((playlists: [], guides: [])),
        ),
        liveLinkResolverProvider.overrideWithValue(_Resolver()),
        playerControllerProvider.overrideWith2(
          (_) =>
              throw StateError('the native player has no place in a browser'),
        ),
      ],
    );
    await container.read(channelsProvider.future);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: home,
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    container.dispose();
    await tester.pump(const Duration(seconds: 5));
  }

  Future<void> play(
    WidgetTester tester, {
    Duration behindLive = Duration.zero,
    bool isPlaying = true,
  }) async {
    report(WebPlaybackSnapshot(isPlaying: isPlaying, behindLive: behindLive));
    await tester.pump();
    await tester.pump();
  }

  String? openUrl() =>
      container.read(webLiveControllerProvider).streamUrl?.toString();

  Future<void> openLarge(WidgetTester tester) => pump(
    tester,
    WebLivePlayerScreen(channel: channels.first, viewBuilder: fakeVideo),
  );

  testWidgets('a live channel opens the browser\'s live player', (
    tester,
  ) async {
    await pump(
      tester,
      VideoPlayerScreen(
        queryId: channels.first.uniqueId,
        type: 'livetv',
        channel: channels.first,
      ),
    );

    expect(find.byType(WebLivePlayerScreen), findsOneWidget);
    expect(openUrl(), 'https://tv.example/1/Main');
    expect(find.text('Rai 1'), findsOneWidget);
    await close(tester);
  });

  testWidgets('the next button changes channel and saves it in recents', (
    tester,
  ) async {
    await openLarge(tester);
    await play(tester);

    await tester.tap(find.byTooltip(l10n.playerNextChannel));
    await tester.pump();
    await tester.pump(WebLiveController.zapDelay);
    await tester.pump();

    expect(openUrl(), 'https://tv.example/2/Main');
    expect(find.text('Rai 2'), findsOneWidget);
    expect(container.read(recentChannelIdsProvider), [
      channels[1].uniqueId,
      channels[0].uniqueId,
    ]);
    await close(tester);
  });

  testWidgets('the arrows change channel, also while one is opening', (
    tester,
  ) async {
    await openLarge(tester);
    await play(tester);
    await tester.pump(const Duration(seconds: 5));

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    await tester.pump(WebLiveController.zapDelay);
    await tester.pump();
    expect(openUrl(), 'https://tv.example/5/Main');

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pump();
    await tester.pump(WebLiveController.zapDelay);
    await tester.pump();
    expect(openUrl(), 'https://tv.example/2/Main');
    await close(tester);
  });

  testWidgets('a typed number opens its channel', (tester) async {
    await openLarge(tester);
    await play(tester);

    await tester.sendKeyEvent(LogicalKeyboardKey.digit5);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    await tester.pump(WebLiveController.zapDelay);
    await tester.pump();

    expect(openUrl(), 'https://tv.example/5/Main');
    await close(tester);
  });

  for (final hidden in [true, false]) {
    testWidgets('Enter after a number opens it and never pauses, controls '
        '${hidden ? 'hidden' : 'on screen'}', (tester) async {
      await openLarge(tester);
      await play(tester);
      if (hidden) {
        await tester.pump(const Duration(seconds: 5));
        await tester.pump(const Duration(seconds: 1));
      } else {
        tester
            .widgetList<Focus>(find.byType(Focus))
            .map((focus) => focus.focusNode)
            .nonNulls
            .firstWhere((node) => node.debugLabel == 'WebPlayPauseButton')
            .requestFocus();
        await tester.pump();
      }

      await tester.sendKeyEvent(LogicalKeyboardKey.digit5);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      await tester.pump(WebLiveController.zapDelay);
      await tester.pump();

      expect(video.playPause, 0);
      expect(openUrl(), 'https://tv.example/5/Main');
      await close(tester);
    }, variant: TargetPlatformVariant.only(TargetPlatform.windows));
  }

  testWidgets('Source lists the channel\'s sources and opens the one picked', (
    tester,
  ) async {
    await openLarge(tester);
    await play(tester);

    await tester.tap(find.byTooltip(l10n.playerQuality));
    await tester.pumpAndSettle();
    expect(find.text('Main'), findsOneWidget);
    await tester.tap(find.text('Backup'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(openUrl(), 'https://tv.example/1/Backup');
    expect(find.text('Main'), findsNothing);
    await close(tester);
  });

  testWidgets('behind live, the button says how far and goes back', (
    tester,
  ) async {
    await openLarge(tester);
    await play(tester);
    expect(find.text('LIVE'), findsNWidgets(2));

    await play(tester, behindLive: const Duration(seconds: 95));
    await tester.tap(find.text('-1:35'));

    expect(video.backToLive, 1);
    await close(tester);
  });

  testWidgets('a channel with no working source says so, and can be left', (
    tester,
  ) async {
    await openLarge(tester);
    for (var i = 0; i < 6; i++) {
      container.read(webLiveControllerProvider.notifier).handleError('refused');
      await tester.pump(const Duration(seconds: 5));
    }
    await tester.pump();
    expect(find.text(l10n.liveTvStreamUnavailable), findsOneWidget);

    await tester.tap(find.byTooltip(l10n.playerNextChannel));
    await tester.pump();
    await tester.pump(WebLiveController.zapDelay);
    await tester.pump();
    expect(find.text(l10n.liveTvStreamUnavailable), findsNothing);
    expect(openUrl(), 'https://tv.example/2/Main');
    await close(tester);
  });

  testWidgets('the channel list opens over the player and changes channel', (
    tester,
  ) async {
    await openLarge(tester);
    await play(tester);

    await tester.tap(find.byTooltip(l10n.playerChannelList));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(ChannelListPanel), findsOneWidget);
    await tester.tap(find.text('Canale 5'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(WebLiveController.zapDelay);
    await tester.pump();

    expect(openUrl(), 'https://tv.example/5/Main');
    await close(tester);
  });

  group('on a phone', () {
    Future<void> openTab(WidgetTester tester) async {
      await pump(tester, const LiveTvScreen(), size: const Size(400, 800));
      container.read(selectedChannelProvider.notifier).select(channels.first);
      container.read(navIndexProvider.notifier).set(NavTab.liveTv);
      await tester.pump();
      await tester.pump();
      await tester.pump();
    }

    testWidgets('the small player plays the selected channel, and stops on '
        'another tab', (tester) async {
      await openTab(tester);
      expect(find.byType(WebLivePlayer), findsOneWidget);
      expect(find.byType(ChannelListPanel), findsOneWidget);
      expect(openUrl(), 'https://tv.example/1/Main');

      container.read(selectedChannelProvider.notifier).select(channels[1]);
      await tester.pump();
      await tester.pump(WebLiveController.zapDelay);
      await tester.pump();
      expect(openUrl(), 'https://tv.example/2/Main');

      container.read(navIndexProvider.notifier).set(NavTab.home);
      await tester.pump();
      await tester.pump();
      expect(find.byType(WebLivePlayer), findsNothing);
      expect(container.exists(webLiveControllerProvider), isFalse);
      await close(tester);
    });

    testWidgets('its full-screen button opens the large player alone', (
      tester,
    ) async {
      await openTab(tester);
      await tester.tap(find.byTooltip(l10n.playerFullscreen));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(find.byType(WebLivePlayerScreen), findsOneWidget);
      expect(
        find.byType(WebLivePlayer, skipOffstage: false),
        findsOneWidget,
        reason: 'the small one must not play behind it',
      );

      await tester.tap(find.byTooltip(l10n.commonGoBack));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expect(find.byType(WebLivePlayerScreen), findsNothing);
      expect(find.byType(WebLivePlayer), findsOneWidget);
      expect(openUrl(), 'https://tv.example/1/Main');
      await close(tester);
    });
  });
}

/// Reports its controls once, as the real video does.
class _FakeVideo extends StatefulWidget {
  final _Video video;
  final ValueChanged<WebHlsController> onReady;

  const _FakeVideo({required this.video, required this.onReady});

  @override
  State<_FakeVideo> createState() => _FakeVideoState();
}

class _FakeVideoState extends State<_FakeVideo> {
  @override
  void initState() {
    super.initState();
    widget.onReady(widget.video);
  }

  @override
  Widget build(BuildContext context) => const ColoredBox(color: Colors.black);
}
