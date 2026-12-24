import 'package:cinemuse_app/features/video_player/presentation/widgets/player_volume_control.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late FocusNode prevNode;
  late FocusNode muteNode;
  late FocusNode nextNode;

  setUp(() {
    prevNode = FocusNode(debugLabel: 'Prev');
    muteNode = FocusNode(debugLabel: 'Mute');
    nextNode = FocusNode(debugLabel: 'Next');
  });

  tearDown(() {
    prevNode.dispose();
    muteNode.dispose();
    nextNode.dispose();
  });

  Future<void> pumpControl(
    WidgetTester tester, {
    double volume = 0.8,
    bool isMuted = false,
    bool controlsVisible = true,
    VoidCallback? onToggleMute,
    ValueChanged<double>? onVolumeChanged,
    ValueChanged<double>? onVolumeChangeEnd,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 40),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Focus(focusNode: prevNode, child: const SizedBox(width: 24)),
                  PlayerVolumeControl(
                    volume: volume,
                    isMuted: isMuted,
                    controlsVisible: controlsVisible,
                    onToggleMute: onToggleMute ?? () {},
                    onVolumeChanged: onVolumeChanged ?? (_) {},
                    onVolumeChangeEnd: onVolumeChangeEnd,
                    focusNode: muteNode,
                    prevFocusNode: prevNode,
                    nextFocusNode: nextNode,
                  ),
                  Focus(focusNode: nextNode, child: const SizedBox(width: 24)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('icon reflects muted, low, and high volume levels', (
    tester,
  ) async {
    await pumpControl(tester, volume: 0.8);
    expect(find.byIcon(Icons.volume_up_rounded), findsOneWidget);
    expect(find.byTooltip('Mute'), findsOneWidget);

    await pumpControl(tester, volume: 0.3);
    expect(find.byIcon(Icons.volume_down_rounded), findsOneWidget);
    expect(find.byTooltip('Mute'), findsOneWidget);

    await pumpControl(tester, volume: 0.0);
    expect(find.byIcon(Icons.volume_off_rounded), findsOneWidget);
    expect(find.byTooltip('Unmute'), findsOneWidget);

    await pumpControl(tester, volume: 0.8, isMuted: true);
    expect(find.byIcon(Icons.volume_off_rounded), findsOneWidget);
    expect(find.byTooltip('Unmute'), findsOneWidget);
  });

  testWidgets(
    'focus opens vertical popup above speaker, Up/Down step 5%, Left/Right escape',
    (tester) async {
      final changes = <double>[];
      var mutes = 0;
      await pumpControl(
        tester,
        volume: 0.5,
        onToggleMute: () => mutes++,
        onVolumeChanged: changes.add,
      );

      expect(find.byType(Slider), findsNothing);

      muteNode.requestFocus();
      await tester.pumpAndSettle();
      expect(find.byType(Slider), findsOneWidget);
      expect(find.text('50%'), findsNothing);

      // Popup renders as a slim pill directly above the speaker button.
      final buttonRect = tester.getRect(find.byTooltip('Mute'));
      final popupRect = tester.getRect(
        find.byKey(const ValueKey('volume_popup')),
      );
      expect(popupRect.width, lessThanOrEqualTo(32));
      expect(popupRect.height, lessThanOrEqualTo(125));
      expect((popupRect.center.dx - buttonRect.center.dx).abs(), lessThan(2));
      expect(buttonRect.top - popupRect.bottom, inInclusiveRange(4, 12));

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pump();
      expect(changes, [0.55]);
      expect(muteNode.hasFocus, isTrue);

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      expect(changes, [0.55, 0.45]);
      expect(muteNode.hasFocus, isTrue);

      // OK toggles mute while focused.
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(mutes, 1);

      // Right escapes immediately and closes the popup.
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(nextNode.hasFocus, isTrue);
      expect(find.byType(Slider), findsNothing);

      // Re-focus and escape Left.
      muteNode.requestFocus();
      await tester.pumpAndSettle();
      expect(find.byType(Slider), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pumpAndSettle();
      expect(prevNode.hasFocus, isTrue);
      expect(find.byType(Slider), findsNothing);
    },
  );

  testWidgets(
    'hover opens vertical popup, drag changes volume, hide closes it',
    (tester) async {
      final changes = <double>[];
      await pumpControl(tester, volume: 0.5, onVolumeChanged: changes.add);

      final pointer = TestPointer(1, PointerDeviceKind.mouse);
      final center = tester.getCenter(find.byTooltip('Mute'));
      await tester.sendEventToBinding(pointer.hover(center));
      await tester.pumpAndSettle();
      expect(find.byType(Slider), findsOneWidget);
      final buttonRect = tester.getRect(find.byTooltip('Mute'));
      final popupRect = tester.getRect(
        find.byKey(const ValueKey('volume_popup')),
      );
      expect(popupRect.width, lessThanOrEqualTo(32));
      expect(popupRect.height, lessThanOrEqualTo(125));
      expect((popupRect.center.dx - buttonRect.center.dx).abs(), lessThan(2));
      expect(buttonRect.top - popupRect.bottom, inInclusiveRange(4, 12));

      await tester.drag(find.byType(Slider), const Offset(0, -30));
      await tester.pump();
      expect(changes, isNotEmpty);
      expect(changes.last, greaterThan(0.5));

      await pumpControl(
        tester,
        volume: 0.5,
        controlsVisible: false,
        onVolumeChanged: changes.add,
      );
      expect(find.byType(Slider), findsNothing);
    },
  );
}
