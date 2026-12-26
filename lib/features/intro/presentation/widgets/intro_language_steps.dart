import 'package:cinemuse_app/core/presentation/theme/app_theme.dart';
import 'package:cinemuse_app/core/presentation/theme/breakpoints.dart';
import 'package:cinemuse_app/features/explore/presentation/widgets/explore_wall_tiles.dart';
import 'package:cinemuse_app/features/intro/presentation/widgets/intro_step_layout.dart';
import 'package:cinemuse_app/features/settings/application/settings_service.dart';
import 'package:cinemuse_app/features/settings/presentation/widgets/save_settings.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:cinemuse_app/shared/widgets/setting_choice.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The intro's first page: the app's language, which the audio and the
/// subtitles start from.
class IntroWelcomeStep extends ConsumerWidget {
  const IntroWelcomeStep({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final save = settingsSaver(context, ref);
    final language = ref.watch(settingsProvider.select((s) => s.appLanguage));
    return IntroStepLayout(
      children: [
        Image.asset('assets/wordmark-logo.png', height: 80),
        const SizedBox(height: 20),
        IntroHeading(
          title: l10n.introWelcomeTitle,
          description: l10n.introWelcomeQuestion,
        ),
        const SizedBox(height: 16),
        _Choices(
          choices: [
            // Each in its own language, for who can't read the other.
            for (final (code, name) in const [
              ('en', 'English'),
              ('it', 'Italiano'),
            ])
              (
                label: name,
                isPicked: language == code,
                onTap: () => save((s) => s.inLanguage(code)),
              ),
          ],
          takesFocus: true,
        ),
      ],
    );
  }
}

/// The intro's second page: the languages of the audio and the subtitles.
class IntroWatchStep extends ConsumerWidget {
  const IntroWatchStep({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final save = settingsSaver(context, ref);
    final settings = ref.watch(settingsProvider);
    final languages = settingsLanguageChoices(l10n);
    return IntroStepLayout(
      children: [
        IntroHeading(title: l10n.introWatchTitle),
        const SizedBox(height: 20),
        Text(l10n.introAudio, style: DesktopTypography.bodySecondary),
        const SizedBox(height: 8),
        _Choices(
          choices: [
            for (final language in languages)
              (
                label: language.label,
                isPicked: settings.playerLanguage == language.value,
                onTap: () =>
                    save((s) => s.copyWith(playerLanguage: language.value)),
              ),
          ],
          takesFocus: true,
        ),
        const SizedBox(height: 20),
        Text(l10n.introSubtitles, style: DesktopTypography.bodySecondary),
        const SizedBox(height: 8),
        _Choices(
          choices: [
            (
              label: l10n.introSubtitlesOff,
              isPicked: !settings.showSubtitles,
              onTap: () => save((s) => s.copyWith(showSubtitles: false)),
            ),
            for (final language in languages)
              (
                label: language.label,
                isPicked:
                    settings.showSubtitles &&
                    settings.subtitleLanguage == language.value,
                onTap: () => save(
                  (s) => s.copyWith(
                    showSubtitles: true,
                    subtitleLanguage: language.value,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
        IntroNote(l10n.introChangeLater),
      ],
    );
  }
}

typedef _Choice = ({String label, bool isPicked, VoidCallback onTap});

/// A row of buttons, one of them picked; three don't fit side by side on a
/// phone, so they go one under the other.
class _Choices extends StatelessWidget {
  final List<_Choice> choices;

  /// The picked one has the focus when the page opens.
  final bool takesFocus;

  const _Choices({required this.choices, this.takesFocus = false});

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 520),
      child: ExploreTileGrid(
        columns: choices.length > 2 && Breakpoints.isCompact(context)
            ? 1
            : choices.length,
        // Room for the focus ring between the buttons.
        gap: 12,
        children: [
          for (final choice in choices)
            ExploreTextTile(
              label: choice.label,
              isPicked: choice.isPicked,
              onTap: choice.onTap,
              grows: false,
              autofocus: takesFocus && choice.isPicked,
            ),
        ],
      ),
    );
  }
}
