import 'package:cinemuse_app/core/presentation/theme/app_theme.dart';
import 'package:cinemuse_app/features/video_player/application/language_mapper.dart';
import 'package:cinemuse_app/features/video_player/domain/web_hls_models.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'player_sheet.dart';
import 'settings/settings_headers.dart';
import 'settings/settings_tab_bar.dart';
import 'settings/track_tile.dart';

/// Audio and Subtitles sheet for the Web HTML5 `<video>` player.
///
/// Reuses [showPlayerSheet], [SettingsTabBar], [SettingsSectionTitle],
/// [TrackTile], and [LanguageMapper] so it matches the native player's look
/// and language sorting without pulling in `media_kit` state.
class WebTracksSheet extends StatefulWidget {
  final ValueListenable<WebPlaybackSnapshot> snapshotListenable;
  final WebHlsController controller;
  final PlayerSettingsTab initialTab;
  final ValueChanged<PlayerSettingsTab>? onTabChanged;

  const WebTracksSheet({
    super.key,
    required this.snapshotListenable,
    required this.controller,
    this.initialTab = PlayerSettingsTab.audio,
    this.onTabChanged,
  });

  static Future<void> show(
    BuildContext context, {
    required ValueListenable<WebPlaybackSnapshot> snapshotListenable,
    required WebHlsController controller,
    PlayerSettingsTab initialTab = PlayerSettingsTab.audio,
    ValueChanged<PlayerSettingsTab>? onTabChanged,
  }) {
    return showPlayerSheet(
      context,
      WebTracksSheet(
        snapshotListenable: snapshotListenable,
        controller: controller,
        initialTab: initialTab,
        onTabChanged: onTabChanged,
      ),
    );
  }

  @override
  State<WebTracksSheet> createState() => _WebTracksSheetState();
}

class _WebTracksSheetState extends State<WebTracksSheet> {
  static const _tabs = [PlayerSettingsTab.audio, PlayerSettingsTab.subtitles];

  late PlayerSettingsTab _tab = _tabs.contains(widget.initialTab)
      ? widget.initialTab
      : PlayerSettingsTab.audio;
  final _tabNodes = [
    FocusNode(debugLabel: 'WebTracksTab.audio'),
    FocusNode(debugLabel: 'WebTracksTab.subtitles'),
  ];

  @override
  void dispose() {
    for (final node in _tabNodes) {
      node.dispose();
    }
    super.dispose();
  }

  void _selectTab(PlayerSettingsTab tab) {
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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isLandscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;

    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onKeyEvent: _onPanelKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: SettingsTabBar(
              tabs: _tabs,
              selected: _tab,
              focusNodes: _tabNodes,
              onSelect: _selectTab,
            ),
          ),
          Expanded(
            child: ValueListenableBuilder<WebPlaybackSnapshot>(
              valueListenable: widget.snapshotListenable,
              builder: (context, snapshot, _) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(height: isLandscape ? 4 : 12),
                      if (_tab == PlayerSettingsTab.audio)
                        _buildAudioList(snapshot, l10n)
                      else
                        _buildSubtitleList(snapshot, l10n),
                      const SizedBox(height: 24),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAudioList(WebPlaybackSnapshot snapshot, AppLocalizations l10n) {
    final tracks = LanguageMapper.sortedByLanguage<WebMediaTrack>(
      snapshot.audioTracks,
      (_) => SubtitleKind.full,
    );
    final languages = snapshot.videoLanguages;
    // iPhones list the video's own sound as one track without a name.
    final isVideoSound =
        tracks.isEmpty ||
        (tracks.length == 1 &&
            LanguageMapper.trackLanguage(tracks.single) == null);
    if (isVideoSound && languages.isNotEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SettingsSectionTitle(l10n.playerAudioTracks),
          TrackTile(
            track: null,
            customTitle: [
              for (final language in languages)
                LanguageMapper.getDisplayLanguage(language, l10n),
            ].join(', '),
            isSelected: true,
            autofocus: true,
            onPick: () {},
          ),
        ],
      );
    }
    if (tracks.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
          l10n.playerNoAudioFound,
          style: const TextStyle(color: AppTheme.textMuted),
          textAlign: TextAlign.center,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsSectionTitle(l10n.playerAudioTracks),
        for (final (pos, track) in tracks.indexed)
          TrackTile(
            track: track,
            isSelected: track.index == snapshot.activeAudioIndex,
            autofocus:
                track.index == snapshot.activeAudioIndex ||
                (snapshot.activeAudioIndex < 0 && pos == 0),
            onPick: () => widget.controller.selectAudioTrack(track.index),
          ),
      ],
    );
  }

  Widget _buildSubtitleList(
    WebPlaybackSnapshot snapshot,
    AppLocalizations l10n,
  ) {
    final tracks = LanguageMapper.sortedByLanguage<WebMediaTrack>(
      snapshot.subtitleTracks,
      (t) => t.kind,
    );
    final isOff = snapshot.activeSubtitleIndex < 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TrackTile(
          track: null,
          customTitle: l10n.playerTrackOff,
          color: AppTheme.textMuted,
          isSelected: isOff,
          autofocus: isOff,
          onPick: () => widget.controller.selectSubtitleTrack(-1),
        ),
        if (tracks.isNotEmpty) ...[
          const Divider(
            color: AppTheme.borderSubtle,
            height: 32,
            indent: 8,
            endIndent: 8,
          ),
          SettingsSectionTitle(l10n.playerInternalTracks),
          for (final track in tracks)
            TrackTile(
              track: track,
              kind: track.kind,
              isSelected: track.index == snapshot.activeSubtitleIndex,
              autofocus: track.index == snapshot.activeSubtitleIndex,
              onPick: () => widget.controller.selectSubtitleTrack(track.index),
            ),
        ],
      ],
    );
  }
}
