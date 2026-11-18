import 'package:cinemuse_app/core/presentation/theme/app_theme.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:cinemuse_app/shared/widgets/dpad_focusable.dart';
import 'package:flutter/material.dart';

/// "More filters", on Explore's opening screen and over its list, with how
/// many of its filters are changed.
class ExploreFiltersButton extends StatelessWidget {
  final VoidCallback onTap;

  /// Shown in a small badge when above 0.
  final int count;

  const ExploreFiltersButton({super.key, required this.onTap, this.count = 0});

  @override
  Widget build(BuildContext context) {
    return DpadFocusable(
      onTap: onTap,
      scale: 1.05,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          color: AppTheme.secondary,
          borderRadius: AppTheme.radius12,
          border: Border.all(color: AppTheme.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.tune_outlined,
              size: 18,
              color: AppTheme.textSecondary,
            ),
            const SizedBox(width: 8),
            Text(
              AppLocalizations.of(context)!.exploreMoreFilters,
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
            if (count > 0) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7),
                decoration: const BoxDecoration(
                  color: AppTheme.accent,
                  borderRadius: AppTheme.radiusFull,
                ),
                child: Text(
                  '$count',
                  style: DesktopTypography.settingsValue.copyWith(
                    color: AppTheme.textWhite,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
