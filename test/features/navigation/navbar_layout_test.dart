import 'package:cinemuse_app/core/presentation/theme/app_theme.dart';
import 'package:cinemuse_app/core/services/system/app_full_screen.dart';
import 'package:cinemuse_app/core/utils/platform_info.dart';
import 'package:cinemuse_app/features/navigation/presentation/bottom_navbar.dart';
import 'package:cinemuse_app/features/navigation/presentation/nav_pill.dart';
import 'package:cinemuse_app/features/navigation/presentation/navbar.dart';
import 'package:cinemuse_app/features/navigation/presentation/window_buttons.dart';
import 'package:cinemuse_app/features/updates/application/update_service.dart';
import 'package:cinemuse_app/features/updates/domain/update_state.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:cinemuse_app/l10n/app_localizations_en.dart';
import 'package:cinemuse_app/l10n/app_localizations_it.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cinemuse_app/core/application/provider_retry.dart';

/// A new version is out when [latestVersion] is set.
class _FixedUpdateNotifier extends UpdateNotifier {
  final String? latestVersion;

  _FixedUpdateNotifier(this.latestVersion);

  @override
  UpdateState build() => UpdateState(
    status: latestVersion == null
        ? UpdateStatus.upToDate
        : UpdateStatus.available,
    latestVersion: latestVersion,
  );
}

// REV-51: the navbar layout follows the shell's width rule on every
// platform; only the window buttons depend on the platform.
void main() {
  Future<void> pumpNavbar(
    WidgetTester tester, {
    required Size size,
    bool isCompact = false,
    int index = 0,
    bool isSettingsOpen = false,
    bool isSearchOpen = false,
    bool settles = true,
    VoidCallback? onSettingsTap,
    Locale? locale,
    bool hasUpdate = false,
    bool isFullScreen = false,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        retry: noProviderRetry,
        overrides: [
          updatesShownProvider.overrideWithValue(true),
          updateProvider.overrideWith(
            () => _FixedUpdateNotifier(hasUpdate ? 'v1.9.3' : null),
          ),
          appFullScreenProvider.overrideWith(
            () => AppFullScreenNotifier(startsOn: isFullScreen),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: AppNavbar(
              currentIndex: index,
              isCompact: isCompact,
              isSettingsOpen: isSettingsOpen,
              isSearchOpen: isSearchOpen,
              onTap: (_) {},
              onSettingsTap: onSettingsTap,
            ),
          ),
        ),
      ),
    );
    if (settles) await tester.pumpAndSettle();
  }

  /// A bar button's place inside the pill's bar.
  Rect rectOf(WidgetTester tester, String label) => tester
      .getRect(
        find.byWidgetPredicate((w) => w is NavPillButton && w.label == label),
      )
      .shift(-tester.getTopLeft(find.byType(NavPill)));

  RRect rounded(Rect rect) =>
      RRect.fromRectAndRadius(rect, Radius.circular(rect.height / 2));

  /// The pill on [rect], with nothing painted before it (no hover).
  PaintPattern pillAt(Rect rect) => paints
    ..rrect(rrect: rounded(rect), color: AppTheme.accentSelectedBg)
    ..rrect(
      rrect: rounded(rect.deflate(0.5)),
      color: AppTheme.accentSelectedBorder,
      style: PaintingStyle.stroke,
    );

  testWidgets('the open page: the pill, 25% purple with a 50% purple border, '
      'and bold white text', (tester) async {
    await pumpNavbar(tester, size: const Size(1280, 720), isCompact: false);

    expect(AppTheme.accentSelectedBg, AppTheme.accent.withValues(alpha: 0.25));
    expect(AppTheme.accentSelectedBorder.a, closeTo(0.5, 0.001));
    expect(find.byType(NavPill), pillAt(rectOf(tester, 'Home')));
    final style = tester.widget<Text>(find.text('Home')).style;
    expect(style?.fontWeight, FontWeight.bold);
    expect(style?.color, AppTheme.textWhite);
  });

  testWidgets('every button is as tall, the two icons are circles', (
    tester,
  ) async {
    await pumpNavbar(tester, size: const Size(1280, 720), isCompact: false);

    for (final label in ['Home', 'Explore', 'Live TV', 'Library']) {
      expect(rectOf(tester, label).height, 38, reason: label);
    }
    for (final label in ['Search', 'Settings']) {
      expect(rectOf(tester, label).size, const Size(38, 38), reason: label);
    }
    // The same room at both ends of the bar.
    final bar = tester.getRect(find.byType(NavPill));
    expect(rectOf(tester, 'Home').left, 0);
    expect(rectOf(tester, 'Settings').right, bar.width);
  });

  testWidgets('the pill glides to the picked tab, turns around halfway, and '
      'the bar never moves', (tester) async {
    const size = Size(1280, 720);
    await pumpNavbar(tester, size: size, isCompact: false);
    final home = rectOf(tester, 'Home');
    final library = rectOf(tester, 'Library');
    final bar = tester.getRect(find.byType(NavPill));

    await pumpNavbar(tester, size: size, index: 3, settles: false);
    await tester.pump(const Duration(milliseconds: 130));
    final halfway = Rect.lerp(
      home,
      library,
      Curves.easeOutCubic.transform(0.5),
    )!;
    expect(find.byType(NavPill), pillAt(halfway));

    // Back to Home from there, not from Library.
    await pumpNavbar(tester, size: size, settles: false);
    expect(find.byType(NavPill), pillAt(halfway));
    await tester.pumpAndSettle();
    expect(find.byType(NavPill), pillAt(home));

    await pumpNavbar(tester, size: size, index: 3);
    expect(find.byType(NavPill), pillAt(library));
    expect(tester.getRect(find.byType(NavPill)), bar);
    expect(rectOf(tester, 'Home'), home);
  });

  testWidgets('the pill is on Settings and on the search while they are open', (
    tester,
  ) async {
    const size = Size(1280, 720);
    await pumpNavbar(tester, size: size, index: 1, isSettingsOpen: true);
    expect(find.byType(NavPill), pillAt(rectOf(tester, 'Settings')));
    expect(
      tester.widget<Text>(find.text('Explore')).style?.fontWeight,
      FontWeight.w500,
    );

    // The search opened over Settings.
    await pumpNavbar(
      tester,
      size: size,
      index: 1,
      isSettingsOpen: true,
      isSearchOpen: true,
    );
    expect(find.byType(NavPill), pillAt(rectOf(tester, 'Search')));
  });

  testWidgets("the device's animations off: the pill jumps", (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    const size = Size(1280, 720);
    await pumpNavbar(tester, size: size);
    await pumpNavbar(tester, size: size, index: 3, settles: false);
    await tester.pump(const Duration(milliseconds: 20));

    expect(find.byType(NavPill), pillAt(rectOf(tester, 'Library')));
  });

  testWidgets('the hover appears on a button, slides to the next one and '
      'leaves with the mouse', (tester) async {
    await pumpNavbar(tester, size: const Size(1280, 720), isCompact: false);
    final explore = rectOf(tester, 'Explore');
    final liveTv = rectOf(tester, 'Live TV');
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    PaintPattern hoverAt(Rect rect) => paints
      ..rrect(rrect: rounded(rect), color: AppTheme.accentHoverBg)
      ..rrect(color: AppTheme.accentSelectedBg);

    await mouse.moveTo(tester.getCenter(find.text('Explore')));
    await tester.pumpAndSettle();
    expect(find.byType(NavPill), hoverAt(explore));

    await mouse.moveTo(tester.getCenter(find.text('Live TV')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      find.byType(NavPill),
      hoverAt(Rect.lerp(explore, liveTv, Curves.easeOutCubic.transform(0.5))!),
    );
    await tester.pumpAndSettle();
    expect(find.byType(NavPill), hoverAt(liveTv));

    await mouse.moveTo(Offset.zero);
    await tester.pumpAndSettle();
    expect(find.byType(NavPill), pillAt(rectOf(tester, 'Home')));
  });

  testWidgets(
    'Windows: the window buttons in a window, none in full screen',
    (tester) async {
      const channel = MethodChannel('window_manager');
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        (call) async => call.method == 'isMaximized' ? false : null,
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          channel,
          null,
        ),
      );
      await pumpNavbar(tester, size: const Size(1280, 720), isCompact: false);
      expect(find.byType(AppWindowButtons), findsOneWidget);

      // A fresh app: the full-screen state is set when it starts.
      await tester.pumpWidget(const SizedBox());
      await pumpNavbar(
        tester,
        size: const Size(1280, 720),
        isCompact: false,
        isFullScreen: true,
      );
      expect(find.byType(AppWindowButtons), findsNothing);
      expect(find.text('Home'), findsOneWidget);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.windows),
  );

  testWidgets(
    'Android at 1280 px shows the tabs and no window buttons',
    (tester) async {
      await pumpNavbar(tester, size: const Size(1280, 720), isCompact: false);

      for (final label in ['Home', 'Explore', 'Live TV', 'Library']) {
        expect(find.text(label), findsOneWidget);
      }
      expect(find.byType(AppWindowButtons), findsNothing);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );

  testWidgets(
    'Android at 400 px shows search and a gear that opens Settings',
    (tester) async {
      var settingsOpened = false;
      await pumpNavbar(
        tester,
        size: const Size(400, 800),
        isCompact: true,
        onSettingsTap: () => settingsOpened = true,
      );

      expect(find.text('Explore'), findsNothing);
      expect(find.byIcon(Icons.search), findsOneWidget);

      expect(find.byIcon(Icons.person_rounded), findsNothing);

      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      expect(settingsOpened, isTrue);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );

  // REV-253: the search icon has a tooltip in the app's language.
  for (final (locale, l10n) in [
    (const Locale('en'), AppLocalizationsEn()),
    (const Locale('it'), AppLocalizationsIt()),
  ]) {
    testWidgets(
      'search tooltip in ${locale.languageCode}',
      (tester) async {
        await pumpNavbar(
          tester,
          size: const Size(1280, 720),
          isCompact: false,
          locale: locale,
        );

        expect(find.byTooltip(l10n.navSearch), findsOneWidget);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.android),
    );
  }

  bool showsDot(WidgetTester tester) => tester
      .widget<Badge>(
        find.ancestor(
          of: find.byIcon(Icons.settings_outlined),
          matching: find.byType(Badge),
        ),
      )
      .isLabelVisible;

  for (final (name, size, isCompact) in [
    ('phone', const Size(400, 800), true),
    ('TV', const Size(1280, 720), false),
  ]) {
    for (final hasUpdate in [false, true]) {
      testWidgets('$name: a dot on the gear only when a new version is out '
          '(new version: $hasUpdate)', (tester) async {
        await pumpNavbar(
          tester,
          size: size,
          isCompact: isCompact,
          hasUpdate: hasUpdate,
        );
        expect(showsDot(tester), hasUpdate);
      });
    }
  }

  testWidgets('Web shows the Live TV tab in the top and bottom navbars', (
    tester,
  ) async {
    PlatformInfo.setWebForTesting(true);
    addTearDown(() => PlatformInfo.setWebForTesting(null));
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    int? selectedTab;
    await tester.pumpWidget(
      ProviderScope(
        retry: noProviderRetry,
        overrides: [
          updatesShownProvider.overrideWithValue(false),
          updateProvider.overrideWith(() => _FixedUpdateNotifier(null)),
          appFullScreenProvider.overrideWith(
            () => AppFullScreenNotifier(startsOn: false),
          ),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: AppNavbar(
              currentIndex: 0,
              isCompact: false,
              onTap: (i) => selectedTab = i,
            ),
            bottomNavigationBar: AppBottomNavbar(
              currentIndex: 0,
              onTap: (i) => selectedTab = i,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Library'), findsNWidgets(2));
    expect(find.text('Live TV'), findsNWidgets(2));
    await tester.tap(find.text('Live TV').first);
    await tester.pump();
    expect(selectedTab, 2);
    await tester.tap(find.text('Library').first);
    await tester.pump();
    expect(selectedTab, 3);
  });
}
