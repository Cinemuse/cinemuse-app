import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cinemuse_app/core/presentation/theme/app_theme.dart';
import 'package:cinemuse_app/core/presentation/theme/breakpoints.dart';
import 'package:cinemuse_app/features/video_player/application/cast_providers.dart';
import 'package:cinemuse_app/features/video_player/application/player_provider.dart';
import 'package:cinemuse_app/features/video_player/domain/player_models.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:cinemuse_app/shared/widgets/app_bottom_sheet.dart';
import 'package:cinemuse_app/shared/widgets/dpad_focusable.dart';

import 'settings/cast_devices_view.dart';
import 'settings/live_tv_quality_view.dart';
import 'settings/quality_settings_view.dart';
import 'settings/settings_headers.dart';
import 'settings/settings_tab_bar.dart';
import 'settings/subtitle_appearance_view.dart';
import 'settings/track_settings_view.dart';
export 'settings/settings_tab_bar.dart' show PlayerSettingsTab;

/// The player's settings sheets: the sources and files (live TV: its quality
/// list), the tracks and subtitle look, or the Cast device list.
enum PlayerSettingsKind { source, tracks, cast }

/// The player's settings: a sheet rising in the bottom-right corner, so the
/// video and its subtitles stay in sight; centred under the video on a
/// phone held upright. The source list has no tabs; the tracks have Audio,
/// Subtitles and Look.
class PlayerSettingsPanel extends ConsumerStatefulWidget {
  final CinemaPlayerState state;
  final PlayerParams params;
  final PlayerSettingsKind kind;
  final PlayerSettingsTab initialTab;

  /// The player opens the next panel on the last tab used.
  final ValueChanged<PlayerSettingsTab>? onTabChanged;

  const PlayerSettingsPanel({
    super.key,
    required this.state,
    required this.params,
    required this.kind,
    this.initialTab = PlayerSettingsTab.audio,
    this.onTabChanged,
  });

  static Future<void> show(
    BuildContext context,
    CinemaPlayerState state,
    PlayerParams params, {
    required PlayerSettingsKind kind,
    PlayerSettingsTab initialTab = PlayerSettingsTab.audio,
    ValueChanged<PlayerSettingsTab>? onTabChanged,
  }) {
    final isUpright = MediaQuery.orientationOf(context) == Orientation.portrait;
    return AppBottomSheet.show(
      context: context,
      // The subtitles change live beside the panel: the video stays bright.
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
        child: PlayerSettingsPanel(
          state: state,
          params: params,
          kind: kind,
          initialTab: initialTab,
          onTabChanged: onTabChanged,
        ),
      ),
    );
  }

  @override
  ConsumerState<PlayerSettingsPanel> createState() =>
      _PlayerSettingsPanelState();
}

List<PlayerSettingsTab> _availableTabs(CinemaPlayerState state) {
  if (!state.isCasting) return PlayerSettingsTab.values;
  final cast = state.cast!;
  return [
    if (cast.audioTracks.isNotEmpty) PlayerSettingsTab.audio,
    if (!state.isLive || cast.textTracks.isNotEmpty)
      PlayerSettingsTab.subtitles,
  ];
}

class _PlayerSettingsPanelState extends ConsumerState<PlayerSettingsPanel> {
  late PlayerSettingsTab _tab = widget.initialTab;
  bool get _hasTabs => widget.kind == PlayerSettingsKind.tracks;
  final _tabNodes = [
    for (final tab in PlayerSettingsTab.values)
      FocusNode(debugLabel: 'PlayerSettingsTab.${tab.name}'),
  ];
  final _contentNode = FocusNode(debugLabel: 'PlayerSettingsContent');

  CinemaPlayerState get _currentState =>
      ref.read(playerControllerProvider(widget.params)).value ?? widget.state;

  @override
  void initState() {
    super.initState();
    // After the lists' autofocus, which runs in a microtask.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => scheduleMicrotask(_focusSomething),
    );
  }

  @override
  void dispose() {
    for (final node in _tabNodes) {
      node.dispose();
    }
    _contentNode.dispose();
    super.dispose();
  }

  /// A list with no option on (no sources yet) focuses nothing; the keys
  /// still need a target in the panel.
  void _focusSomething() {
    if (!mounted || _contentNode.hasFocus) return;
    if (_tabNodes.any((node) => node.hasFocus)) return;
    final tabs = _availableTabs(_currentState);
    final effectiveTab = tabs.contains(_tab)
        ? _tab
        : (tabs.isNotEmpty ? tabs.first : _tab);
    final hasTabBar = _hasTabs && tabs.length > 1;
    if (!hasTabBar) {
      _contentNode.traversalDescendants.firstOrNull?.requestFocus();
    } else {
      _tabNodes[effectiveTab.index].requestFocus();
    }
  }

  void _select(PlayerSettingsTab tab) {
    if (tab == _tab) return;
    setState(() => _tab = tab);
    widget.onTabChanged?.call(tab);
  }

  KeyEventResult _onPanelKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.escape ||
        key == LogicalKeyboardKey.goBack ||
        key == LogicalKeyboardKey.gameButtonB) {
      Navigator.of(context).pop();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  KeyEventResult _onContentKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    final tabs = _availableTabs(_currentState);
    final effectiveTab = tabs.contains(_tab)
        ? _tab
        : (tabs.isNotEmpty ? tabs.first : _tab);
    final hasTabBar = _hasTabs && tabs.length > 1;
    // Up from the first row goes to the selected tab, not the one above.
    if (key == LogicalKeyboardKey.arrowUp && hasTabBar && _isOnFirstRow()) {
      _tabNodes[effectiveTab.index].requestFocus();
      return KeyEventResult.handled;
    }
    // Only the look controls have something at their side.
    final isSideways =
        key == LogicalKeyboardKey.arrowLeft ||
        key == LogicalKeyboardKey.arrowRight;
    if (isSideways && !(_hasTabs && effectiveTab == PlayerSettingsTab.look)) {
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  bool _isOnFirstRow() {
    final focused = FocusManager.instance.primaryFocus;
    final rows = _contentNode.traversalDescendants;
    if (focused == null || rows.isEmpty) return false;
    final top = rows.map((node) => node.rect.top).reduce(math.min);
    return focused.rect.top <= top + 1;
  }

  @override
  Widget build(BuildContext context) {
    final state =
        ref.watch(playerControllerProvider(widget.params)).value ??
        widget.state;
    final l10n = AppLocalizations.of(context)!;
    final tabs = _availableTabs(state);
    final effectiveTab = tabs.contains(_tab)
        ? _tab
        : (tabs.isNotEmpty ? tabs.first : _tab);
    final hasTabBar = _hasTabs && tabs.length > 1;

    final Widget header;
    if (widget.kind == PlayerSettingsKind.cast) {
      header = Row(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: SettingsPanelTitle(l10n.castConnectDevice),
            ),
          ),
          DpadFocusable(
            onTap: () => ref.invalidate(castDiscoveredDevicesProvider),
            scale: 1.08,
            borderRadius: AppTheme.radiusFull,
            builder: (context, isFocused, isHovered, _) {
              final active = isFocused || isHovered;
              return Tooltip(
                message: l10n.castRefresh,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: active
                        ? AppTheme.accent.withValues(alpha: 0.22)
                        : null,
                    border: active
                        ? Border.all(color: AppTheme.borderSubtle, width: 1.5)
                        : null,
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.refresh_rounded,
                    size: 20,
                    color: active ? AppTheme.textWhite : AppTheme.textSecondary,
                  ),
                ),
              );
            },
            child: const SizedBox.shrink(),
          ),
        ],
      );
    } else if (!_hasTabs) {
      header = Padding(
        padding: const EdgeInsets.all(8),
        child: SettingsPanelTitle(l10n.playerSelectQuality),
      );
    } else if (hasTabBar) {
      header = SettingsTabBar(
        tabs: tabs,
        selected: effectiveTab,
        focusNodes: [for (final t in tabs) _tabNodes[t.index]],
        onSelect: _select,
      );
    } else {
      header = Padding(
        padding: const EdgeInsets.all(8),
        child: SettingsPanelTitle(
          effectiveTab == PlayerSettingsTab.audio
              ? l10n.playerAudio
              : l10n.playerSubtitles,
        ),
      );
    }

    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onKeyEvent: _onPanelKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: header,
          ),
          Expanded(
            child: Focus(
              focusNode: _contentNode,
              canRequestFocus: false,
              skipTraversal: true,
              onKeyEvent: _onContentKey,
              child: KeyedSubtree(
                key: ValueKey(_hasTabs ? effectiveTab : widget.kind),
                child: _TabContent(
                  kind: widget.kind,
                  tab: _hasTabs ? effectiveTab : null,
                  state: state,
                  params: widget.params,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The list of one tab; the source list (live TV: its quality list) or Cast
/// devices when [tab] is null.
class _TabContent extends StatelessWidget {
  final PlayerSettingsKind kind;
  final PlayerSettingsTab? tab;
  final CinemaPlayerState state;
  final PlayerParams params;

  const _TabContent({
    required this.kind,
    required this.tab,
    required this.state,
    required this.params,
  });

  @override
  Widget build(BuildContext context) {
    if (kind == PlayerSettingsKind.cast) {
      return CastDevicesView(state: state, params: params);
    }
    return switch (tab) {
      null when state.isLive => LiveTvQualityView(state: state, params: params),
      null => QualitySettingsView(state: state, params: params),
      PlayerSettingsTab.audio => TrackSettingsView(
        state: state,
        params: params,
        isSubtitle: false,
      ),
      PlayerSettingsTab.subtitles => TrackSettingsView(
        state: state,
        params: params,
        isSubtitle: true,
      ),
      PlayerSettingsTab.look => SubtitleAppearanceView(
        state: state,
        params: params,
      ),
    };
  }
}
