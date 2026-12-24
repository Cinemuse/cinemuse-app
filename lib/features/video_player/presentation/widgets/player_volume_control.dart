import 'dart:async';

import 'package:cinemuse_app/core/presentation/theme/app_theme.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/player_control_button.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:cinemuse_app/shared/widgets/focus_ring.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Speaker mute button that pops open a vertical volume slider above it on
/// hover or keyboard/remote focus.
///
/// Clicking or pressing OK toggles mute; Up/Down step volume by 5% while
/// focused; Left/Right always move out to neighboring controls and close the
/// popup.
class PlayerVolumeControl extends StatefulWidget {
  final double volume;
  final bool isMuted;
  final bool controlsVisible;
  final VoidCallback onToggleMute;
  final ValueChanged<double> onVolumeChanged;
  final ValueChanged<double>? onVolumeChangeEnd;
  final FocusNode focusNode;
  final FocusNode? prevFocusNode;
  final FocusNode? nextFocusNode;
  final VoidCallback? onInteraction;

  const PlayerVolumeControl({
    super.key,
    required this.volume,
    this.isMuted = false,
    this.controlsVisible = true,
    required this.onToggleMute,
    required this.onVolumeChanged,
    this.onVolumeChangeEnd,
    required this.focusNode,
    this.prevFocusNode,
    this.nextFocusNode,
    this.onInteraction,
  });

  @override
  State<PlayerVolumeControl> createState() => _PlayerVolumeControlState();
}

class _PlayerVolumeControlState extends State<PlayerVolumeControl> {
  static const double _step = 0.05;
  static const double _popupWidth = 28;
  static const double _sliderHeight = 92;
  static const Duration _hoverCloseDelay = Duration(milliseconds: 120);

  final LayerLink _layerLink = LayerLink();
  final OverlayPortalController _portalController = OverlayPortalController();

  bool _isFocused = false;
  bool _isButtonHovered = false;
  bool _isPopupHovered = false;
  bool _isDragging = false;
  Timer? _closeTimer;

  double get _effectiveVolume =>
      widget.isMuted ? 0.0 : widget.volume.clamp(0.0, 1.0);

  bool get _shouldShowPopup =>
      widget.controlsVisible &&
      (_isFocused || _isButtonHovered || _isPopupHovered || _isDragging);

  @override
  void initState() {
    super.initState();
    _isFocused = widget.focusNode.hasFocus;
    widget.focusNode.addListener(_onFocusChanged);
    FocusRing.isKeyInput.addListener(_onInputChanged);
    if (_shouldShowPopup) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _syncPortal());
    }
  }

  @override
  void didUpdateWidget(PlayerVolumeControl oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      oldWidget.focusNode.removeListener(_onFocusChanged);
      _isFocused = widget.focusNode.hasFocus;
      widget.focusNode.addListener(_onFocusChanged);
    }
    if (!widget.controlsVisible && oldWidget.controlsVisible) {
      _closeTimer?.cancel();
      _isButtonHovered = false;
      _isPopupHovered = false;
      _isDragging = false;
      WidgetsBinding.instance.addPostFrameCallback((_) => _syncPortal());
    }
  }

  @override
  void dispose() {
    _closeTimer?.cancel();
    widget.focusNode.removeListener(_onFocusChanged);
    FocusRing.isKeyInput.removeListener(_onInputChanged);
    super.dispose();
  }

  void _onFocusChanged() {
    if (!mounted) return;
    final focused = widget.focusNode.hasFocus;
    if (focused == _isFocused) return;
    _isFocused = focused;
    if (focused) _closeTimer?.cancel();
    _syncPortal();
    setState(() {});
  }

  void _onInputChanged() {
    if (mounted && _portalController.isShowing) {
      setState(() {});
    }
  }

  void _syncPortal() {
    if (!mounted) return;
    if (_shouldShowPopup) {
      if (!_portalController.isShowing) _portalController.show();
    } else {
      if (_portalController.isShowing) _portalController.hide();
    }
  }

  void _scheduleCloseIfIdle() {
    _closeTimer?.cancel();
    if (_shouldShowPopup) return;
    _closeTimer = Timer(_hoverCloseDelay, _syncPortal);
  }

  void _setButtonHovered(bool hovered) {
    _isButtonHovered = hovered;
    if (hovered) {
      _closeTimer?.cancel();
      _syncPortal();
    } else {
      _scheduleCloseIfIdle();
    }
  }

  void _setPopupHovered(bool hovered) {
    _isPopupHovered = hovered;
    if (hovered) {
      _closeTimer?.cancel();
      _syncPortal();
    } else {
      _scheduleCloseIfIdle();
    }
  }

  IconData _iconFor(double value) {
    if (value <= 0) return Icons.volume_off_rounded;
    if (value < 0.5) return Icons.volume_down_rounded;
    return Icons.volume_up_rounded;
  }

  void _stepVolume(double delta) {
    final next =
        ((_effectiveVolume + delta).clamp(0.0, 1.0) * 100).round() / 100;
    widget.onVolumeChanged(next);
    widget.onVolumeChangeEnd?.call(next);
  }

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    if (event is KeyDownEvent) {
      widget.onInteraction?.call();
    }
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowUp) {
      _stepVolume(_step);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowDown) {
      _stepVolume(-_step);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowLeft) {
      if (event is KeyDownEvent) widget.prevFocusNode?.requestFocus();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowRight) {
      if (event is KeyDownEvent) widget.nextFocusNode?.requestFocus();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  Widget _buildPopup(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final effective = _effectiveVolume;
    final activeColor = (_isFocused && FocusRing.isKeyInput.value)
        ? AppTheme.accent
        : AppTheme.textWhite;

    return Positioned(
      left: 0,
      top: 0,
      child: CompositedTransformFollower(
        link: _layerLink,
        showWhenUnlinked: false,
        targetAnchor: Alignment.topCenter,
        followerAnchor: Alignment.bottomCenter,
        child: MouseRegion(
          onEnter: (_) => _setPopupHovered(true),
          onExit: (_) => _setPopupHovered(false),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Material(
              type: MaterialType.transparency,
              child: Semantics(
                label: l10n.playerVolume,
                child: Container(
                  key: const ValueKey('volume_popup'),
                  width: _popupWidth,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceOverlay,
                    borderRadius: AppTheme.radiusFull,
                    border: Border.all(color: AppTheme.borderSubtle, width: 1),
                    boxShadow: AppTheme.shadowCard,
                  ),
                  child: SizedBox(
                    height: _sliderHeight,
                    child: ExcludeFocus(
                      child: RotatedBox(
                        quarterTurns: 3,
                        child: SliderTheme(
                          data: SliderThemeData(
                            trackHeight: 3,
                            thumbShape: const RoundSliderThumbShape(
                              enabledThumbRadius: 5,
                            ),
                            overlayShape: const RoundSliderOverlayShape(
                              overlayRadius: 9,
                            ),
                            activeTrackColor: activeColor,
                            inactiveTrackColor: AppTheme.borderSubtle,
                            thumbColor: activeColor,
                            overlayColor: AppTheme.accentGlow,
                          ),
                          child: Slider(
                            value: effective,
                            min: 0,
                            max: 1,
                            onChangeStart: (_) {
                              _isDragging = true;
                              _closeTimer?.cancel();
                              widget.onInteraction?.call();
                            },
                            onChanged: (value) {
                              widget.onInteraction?.call();
                              widget.onVolumeChanged(value);
                            },
                            onChangeEnd: (value) {
                              _isDragging = false;
                              widget.onInteraction?.call();
                              widget.onVolumeChangeEnd?.call(value);
                              _scheduleCloseIfIdle();
                            },
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final effective = _effectiveVolume;

    return CompositedTransformTarget(
      link: _layerLink,
      child: OverlayPortal(
        controller: _portalController,
        overlayChildBuilder: _buildPopup,
        child: MouseRegion(
          onEnter: (_) => _setButtonHovered(true),
          onExit: (_) => _setButtonHovered(false),
          child: PlayerControlButton(
            icon: _iconFor(effective),
            tooltip: effective <= 0 ? l10n.playerUnmute : l10n.playerMute,
            showTooltip: false,
            focusNode: widget.focusNode,
            onKeyEvent: _handleKey,
            onTap: () {
              widget.onInteraction?.call();
              widget.onToggleMute();
            },
          ),
        ),
      ),
    );
  }
}
