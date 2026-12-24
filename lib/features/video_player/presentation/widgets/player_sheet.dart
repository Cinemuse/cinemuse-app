import 'dart:math' as math;

import 'package:cinemuse_app/core/presentation/theme/app_theme.dart';
import 'package:cinemuse_app/core/presentation/theme/breakpoints.dart';
import 'package:cinemuse_app/shared/widgets/app_bottom_sheet.dart';
import 'package:flutter/material.dart';

/// Opens a player's settings sheet: in the bottom-right corner, or under the
/// video on a phone held upright. The video stays bright beside it.
Future<void> showPlayerSheet(BuildContext context, Widget child) {
  final isUpright = MediaQuery.orientationOf(context) == Orientation.portrait;
  return AppBottomSheet.show(
    context: context,
    barrierColor: Colors.transparent,
    // Upright, the video player keeps the top 40% for the video.
    heightFactor: isUpright ? 0.6 : 1,
    cornerWidth: isUpright
        ? null
        : math.max(
            Breakpoints.sideSheetMin,
            MediaQuery.sizeOf(context).width / 3,
          ),
    child: AppBottomSheet(
      blurSigma: 12,
      backgroundColor: AppTheme.glass.withValues(alpha: 0.8),
      border: Border.all(
        color: AppTheme.border.withValues(alpha: 0.1),
        width: 1.5,
      ),
      child: child,
    ),
  );
}
