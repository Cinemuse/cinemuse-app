import 'package:cinemuse_app/core/presentation/theme/app_theme.dart';
import 'package:cinemuse_app/shared/widgets/heading_button.dart';
import 'package:flutter/material.dart';

/// Opens a screen's filter sheet, with how many of its filters are changed.
class FiltersButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  /// Shown in a small badge when above 0.
  final int count;
  final FocusNode? focusNode;

  const FiltersButton({
    super.key,
    required this.label,
    required this.onTap,
    this.count = 0,
    this.focusNode,
  });

  @override
  Widget build(BuildContext context) {
    return HeadingButton(
      focusNode: focusNode,
      icon: Icons.tune_outlined,
      label: label,
      onTap: onTap,
      badge: count == 0
          ? null
          : Container(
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
    );
  }
}
