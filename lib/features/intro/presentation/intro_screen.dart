import 'package:cinemuse_app/core/presentation/intents.dart';
import 'package:cinemuse_app/core/presentation/theme/app_theme.dart';
import 'package:cinemuse_app/core/presentation/theme/breakpoints.dart';
import 'package:cinemuse_app/core/services/system/app_full_screen.dart';
import 'package:cinemuse_app/core/utils/platform_info.dart';
import 'package:cinemuse_app/features/auth/application/auth_service.dart';
import 'package:cinemuse_app/features/intro/application/intro_titles_provider.dart';
import 'package:cinemuse_app/features/intro/presentation/widgets/intro_basics_step.dart';
import 'package:cinemuse_app/features/intro/presentation/widgets/intro_language_steps.dart';
import 'package:cinemuse_app/features/intro/presentation/widgets/intro_step_layout.dart';
import 'package:cinemuse_app/features/intro/presentation/widgets/intro_titles_step.dart';
import 'package:cinemuse_app/features/navigation/presentation/window_buttons.dart';
import 'package:cinemuse_app/features/search/application/search_provider.dart';
import 'package:cinemuse_app/features/search/application/search_state.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:cinemuse_app/shared/widgets/window_drag_area.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What a new account sees over Home at its first sign-in: the languages,
/// a few titles they love, and the basics. Every choice is saved as it is
/// made. Closes with true once finished or skipped.
class IntroScreen extends ConsumerStatefulWidget {
  const IntroScreen({super.key});

  static Route<bool> route() => PageRouteBuilder<bool>(
    // Keeps Home awake underneath: it takes the new language and the loved
    // titles as they are picked. A covered page is paused by Riverpod, which
    // fails when it wakes up with changed data.
    opaque: false,
    pageBuilder: (_, _, _) => const IntroScreen(),
    transitionsBuilder: (_, animation, _, child) =>
        FadeTransition(opacity: animation, child: child),
  );

  @override
  ConsumerState<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends ConsumerState<IntroScreen> {
  static const _steps = [
    IntroWelcomeStep(),
    IntroWatchStep(),
    IntroTitlesStep(),
    IntroBasicsStep(),
  ];

  int _step = 0;

  bool get _isLast => _step == _steps.length - 1;

  void _goTo(int step) {
    _clearSearch();
    setState(() => _step = step);
  }

  void _finish() {
    _clearSearch();
    Navigator.of(context).pop(true);
  }

  // The main search shares its results: it must open empty.
  void _clearSearch() => ref.read(searchProvider.notifier).clear();

  /// The remote's Back, the phone's and Escape: closes the search, or goes
  /// back a page. On the first page only Android's own Back does something:
  /// it leaves the app, as on Home.
  void _back({required bool canExitApp}) {
    if (ref.read(searchProvider).status != SearchStatus.initial) {
      _clearSearch();
    } else if (_step > 0) {
      _goTo(_step - 1);
    } else if (canExitApp) {
      // Closes the Android activity; nothing to wait for after it.
      SystemNavigator.pop().ignore();
    }
  }

  @override
  Widget build(BuildContext context) {
    // Loaded from the first page and kept while the pages change.
    ref.listen(introTitlesProvider, (_, _) {});
    // Signed out from elsewhere: the sign-in page is under this one.
    ref.listen(authProvider.select((user) => user.value == null), (
      _,
      isSignedOut,
    ) {
      if (isSignedOut) Navigator.of(context).pop();
    });
    final l10n = AppLocalizations.of(context)!;
    final hasWindow =
        PlatformInfo.hasWindowControls && !ref.watch(appFullScreenProvider);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back(canExitApp: PlatformInfo.isAndroid);
      },
      child: Actions(
        actions: {
          BackIntent: CallbackAction<BackIntent>(
            onInvoke: (_) {
              _back(canExitApp: false);
              return null;
            },
          ),
        },
        // A new scope for each page, so its first choice takes the focus.
        child: FocusScope(
          key: ValueKey(_step),
          autofocus: true,
          child: Scaffold(
            backgroundColor: AppTheme.primary,
            body: SafeArea(
              child: Column(
                children: [
                  if (hasWindow)
                    const SizedBox(
                      height: 40,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: WindowDragArea(child: SizedBox.expand()),
                          ),
                          AppWindowButtons(),
                        ],
                      ),
                    ),
                  IntroSideMargins(
                    child: SizedBox(
                      height: 56,
                      child: Row(
                        children: [
                          _StepDots(step: _step, count: _steps.length),
                          const Spacer(),
                          if (!_isLast)
                            TextButton(
                              onPressed: _finish,
                              child: Text(l10n.introSkip),
                            ),
                        ],
                      ),
                    ),
                  ),
                  Expanded(child: _steps[_step]),
                  IntroSideMargins(
                    child: Padding(
                      // A TV may cut the picture's last 5%: 27 of its 540.
                      padding: EdgeInsets.only(
                        top: 12,
                        bottom: Breakpoints.isCompact(context) ? 20 : 28,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          if (_step > 0) ...[
                            OutlinedButton(
                              onPressed: () => _goTo(_step - 1),
                              child: Text(l10n.introBack),
                            ),
                            const SizedBox(width: 12),
                          ],
                          ElevatedButton(
                            autofocus: _isLast,
                            onPressed: _isLast
                                ? _finish
                                : () => _goTo(_step + 1),
                            child: Text(
                              _isLast ? l10n.introStart : l10n.introContinue,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// How far along the intro is.
class _StepDots extends StatelessWidget {
  final int step;
  final int count;

  const _StepDots({required this.step, required this.count});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < count; i++)
          Container(
            margin: const EdgeInsets.only(right: 6),
            width: i == step ? 20 : 7,
            height: 7,
            decoration: BoxDecoration(
              color: i == step ? AppTheme.accent : AppTheme.borderSubtle,
              borderRadius: AppTheme.radiusFull,
            ),
          ),
      ],
    );
  }
}
