import 'package:cinemuse_app/core/presentation/theme/app_theme.dart';
import 'package:flutter/material.dart';

/// Floating capsule at top-center displaying the current volume percentage
/// when changed by scroll wheel, keyboard shortcut, mute key, or Cast remote.
class VolumeBrightnessHud extends StatelessWidget {
  final double volume;

  const VolumeBrightnessHud({super.key, required this.volume});

  IconData _iconFor(double value) {
    if (value <= 0) return Icons.volume_off_rounded;
    if (value < 0.5) return Icons.volume_down_rounded;
    return Icons.volume_up_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final clamped = volume.clamp(0.0, 1.0);
    final percentage = (clamped * 100).round();

    return Align(
      alignment: Alignment.topCenter,
      child: Padding(
        padding: const EdgeInsets.only(top: 36.0),
        child: IgnorePointer(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: AppTheme.surfaceOverlay,
              borderRadius: AppTheme.radiusXl,
              border: Border.all(color: AppTheme.borderSubtle, width: 1),
              boxShadow: AppTheme.shadowNeonSm,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(_iconFor(clamped), color: AppTheme.textWhite, size: 18),
                const SizedBox(width: 10),
                SizedBox(
                  width: 90,
                  height: 4,
                  child: ClipRRect(
                    borderRadius: AppTheme.radiusSm,
                    child: LinearProgressIndicator(
                      value: clamped,
                      backgroundColor: AppTheme.borderSubtle,
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        AppTheme.textWhite,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  '$percentage%',
                  style: TextStyle(
                    color: AppTheme.textWhite.withValues(alpha: 0.8),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    fontFamily: 'Outfit',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
