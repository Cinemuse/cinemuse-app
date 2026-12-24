import 'package:cinemuse_app/core/presentation/theme/app_theme.dart';
import 'package:cinemuse_app/shared/widgets/dpad_focusable.dart';
import 'package:flutter/material.dart';

/// Circular icon button shared by the player top bar, bottom bar, and volume
/// control, with D-Pad focus ring and hover feedback.
class PlayerControlButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final FocusNode? focusNode;
  final FocusOnKeyEventCallback? onKeyEvent;
  final bool autofocus;
  final double iconSize;
  final double buttonSize;
  final Color? iconColor;
  final bool showTooltip;

  const PlayerControlButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.focusNode,
    this.onKeyEvent,
    this.autofocus = false,
    this.iconSize = 24,
    this.buttonSize = 40,
    this.iconColor,
    this.showTooltip = true,
  });

  @override
  Widget build(BuildContext context) {
    return DpadFocusable(
      focusNode: focusNode,
      onKeyEvent: onKeyEvent,
      autofocus: autofocus,
      onTap: onTap,
      scale: 1.1,
      borderRadius: BorderRadius.circular(buttonSize / 2),
      builder: (context, isFocused, isHovered, child) {
        final color =
            iconColor ??
            (isFocused || isHovered
                ? AppTheme.textWhite
                : AppTheme.textWhite.withValues(alpha: 0.9));
        final button = AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: buttonSize,
          height: buttonSize,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isFocused || isHovered
                ? AppTheme.accent.withValues(alpha: 0.22)
                : null,
            border: isFocused || isHovered
                ? Border.all(color: AppTheme.borderSubtle, width: 1.5)
                : null,
          ),
          alignment: Alignment.center,
          child: Icon(icon, color: color, size: iconSize),
        );
        if (!showTooltip) {
          return Tooltip(
            message: tooltip,
            triggerMode: TooltipTriggerMode.manual,
            waitDuration: const Duration(days: 365),
            child: button,
          );
        }
        return Tooltip(message: tooltip, child: button);
      },
      child: const SizedBox.shrink(),
    );
  }
}
