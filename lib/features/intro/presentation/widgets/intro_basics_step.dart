import 'package:cinemuse_app/core/presentation/theme/app_theme.dart';
import 'package:cinemuse_app/core/presentation/theme/breakpoints.dart';
import 'package:cinemuse_app/core/utils/platform_info.dart';
import 'package:cinemuse_app/features/intro/presentation/widgets/intro_step_layout.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:flutter/material.dart';

/// The intro's last page: how to find a title, mark it, go on, and open the
/// menu with everything else.
class IntroBasicsStep extends StatelessWidget {
  const IntroBasicsStep({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cards = [
      _BasicCard(
        icon: Icons.search,
        title: l10n.introFindTitle,
        description: l10n.introFindDesc,
      ),
      _BasicCard(
        icon: Icons.check_circle_outline,
        title: l10n.introWatchedTitle,
        description: l10n.introWatchedDesc,
      ),
      _BasicCard(
        icon: Icons.schedule,
        title: l10n.introNextTitle,
        description: l10n.introNextDesc,
      ),
      _BasicCard(
        icon: Icons.more_horiz,
        title: l10n.introMoreTitle,
        description: l10n.introMoreDesc(
          PlatformInfo.isTV
              ? 'remote'
              : PlatformInfo.isTouch
              ? 'touch'
              : 'mouse',
        ),
      ),
    ];
    return IntroStepLayout(
      children: [
        IntroHeading(title: l10n.introBasicsTitle),
        const SizedBox(height: 16),
        if (Breakpoints.isCompact(context))
          Column(spacing: 12, children: cards)
        else
          // Two by two: a remote can't scroll here, so all must fit on a TV.
          for (var i = 0; i < cards.length; i += 2) ...[
            if (i > 0) const SizedBox(height: 12),
            IntrinsicHeight(
              child: Row(
                spacing: 12,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final card in cards.sublist(i, i + 2))
                    Expanded(child: card),
                ],
              ),
            ),
          ],
        if (PlatformInfo.isTV) ...[
          const SizedBox(height: 16),
          IntroNote(l10n.introRemoteHint),
        ],
      ],
    );
  }
}

class _BasicCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;

  const _BasicCard({
    required this.icon,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: AppTheme.radius12,
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppTheme.accent, size: 28),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: DesktopTypography.exploreTileLabel),
                const SizedBox(height: 4),
                IntroNote(description),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
