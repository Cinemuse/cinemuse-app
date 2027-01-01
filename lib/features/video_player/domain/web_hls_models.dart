import 'package:cinemuse_app/features/video_player/application/language_mapper.dart';
import 'package:equatable/equatable.dart';

/// One of a title's videos, as the web's video server lists them.
class WebVideoSource extends Equatable {
  /// The site it comes from.
  final String name;

  /// The languages it can be heard in, as codes (`ITA`, `JPN`).
  final List<String> languages;

  /// The biggest picture's height; 0 when unknown.
  final int height;
  final Uri manifestUrl;

  const WebVideoSource({
    required this.name,
    this.languages = const [],
    this.height = 0,
    required this.manifestUrl,
  });

  @override
  List<Object?> get props => [name, languages, height, manifestUrl];
}

/// Audio or subtitle track exposed by HTML5 `<video>` or `hls.js`.
///
/// Mirrors the `id`, `title`, and `language` shape expected by
/// [LanguageMapper] and [TrackTile] so the Web tracks sheet reuses them
/// without duplication.
class WebMediaTrack extends Equatable {
  final int index;
  final String id;
  final String? title;
  final String? language;
  final SubtitleKind kind;
  final bool isDefault;

  const WebMediaTrack({
    required this.index,
    required this.id,
    this.title,
    this.language,
    this.kind = SubtitleKind.full,
    this.isDefault = false,
  });

  @override
  List<Object?> get props => [index, id, title, language, kind, isDefault];
}

/// Playback lifecycle events emitted by the HTML5 `<video>` element.
enum WebPlaybackEventType { play, pause, seeked, ended, timeupdate }

/// Playback progress/lifecycle event used for Supabase watch tracking.
class WebPlaybackEvent extends Equatable {
  final WebPlaybackEventType type;
  final int positionSeconds;
  final int durationSeconds;

  const WebPlaybackEvent({
    required this.type,
    required this.positionSeconds,
    required this.durationSeconds,
  });

  @override
  List<Object?> get props => [type, positionSeconds, durationSeconds];
}

/// Immutable snapshot of the HTML5 `<video>` player state.
class WebPlaybackSnapshot extends Equatable {
  static const empty = WebPlaybackSnapshot();

  final bool isPlaying;
  final bool isBuffering;
  final bool isMuted;
  final double volume;
  final bool isFullscreen;
  final Duration position;
  final Duration duration;

  /// Live TV: how far the picture is behind the newest moment.
  final Duration behindLive;
  final List<WebMediaTrack> audioTracks;
  final int activeAudioIndex;
  final List<WebMediaTrack> subtitleTracks;

  /// `-1` means subtitles are off.
  final int activeSubtitleIndex;

  /// The languages the video is said to be in, for one without sound tracks.
  final List<String> videoLanguages;

  const WebPlaybackSnapshot({
    this.isPlaying = false,
    this.isBuffering = false,
    this.isMuted = false,
    this.volume = 1.0,
    this.isFullscreen = false,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.behindLive = Duration.zero,
    this.audioTracks = const [],
    this.activeAudioIndex = -1,
    this.subtitleTracks = const [],
    this.activeSubtitleIndex = -1,
    this.videoLanguages = const [],
  });

  WebPlaybackSnapshot copyWith({
    bool? isPlaying,
    Duration? position,
    Duration? duration,
    List<String>? videoLanguages,
  }) {
    return WebPlaybackSnapshot(
      isPlaying: isPlaying ?? this.isPlaying,
      isBuffering: isBuffering,
      isMuted: isMuted,
      volume: volume,
      isFullscreen: isFullscreen,
      position: position ?? this.position,
      duration: duration ?? this.duration,
      behindLive: behindLive,
      audioTracks: audioTracks,
      activeAudioIndex: activeAudioIndex,
      subtitleTracks: subtitleTracks,
      activeSubtitleIndex: activeSubtitleIndex,
      videoLanguages: videoLanguages ?? this.videoLanguages,
    );
  }

  @override
  List<Object?> get props => [
    isPlaying,
    isBuffering,
    isMuted,
    volume,
    isFullscreen,
    position,
    duration,
    behindLive,
    audioTracks,
    activeAudioIndex,
    subtitleTracks,
    activeSubtitleIndex,
    videoLanguages,
  ];
}

/// Imperative handle exposed by the Web HLS video view.
abstract interface class WebHlsController {
  void togglePlayPause();
  void seekTo(Duration position);

  /// Live TV: back to the newest moment, playing.
  void seekToLive();
  void toggleMute();
  void setVolume(double volume);
  void toggleFullscreen();
  void selectAudioTrack(int index);

  /// Selects a subtitle track by [index], or turns subtitles off when `-1`.
  void selectSubtitleTrack(int index);
}

/// Picks the initial audio track index matching [preferredLang], or null to
/// keep the engine's default track.
int? pickInitialWebAudioTrack(
  List<WebMediaTrack> tracks,
  String preferredLang,
) {
  final pref = preferredLang.trim();
  if (tracks.isEmpty || pref.isEmpty) return null;
  for (final track in tracks) {
    if (LanguageMapper.isMatch(track, pref)) {
      return track.index;
    }
  }
  return null;
}

/// Picks the initial subtitle track index matching Cinemuse's native rules:
/// - When [showSubtitles] is true: full track in [preferredSubLang], else CC
///   in [preferredSubLang], else off (`-1`).
/// - When [showSubtitles] is false: forced track matching [activeAudioLang],
///   else off (`-1`).
int pickInitialWebSubtitleTrack({
  required List<WebMediaTrack> subtitleTracks,
  required bool showSubtitles,
  required String preferredSubLang,
  required String? activeAudioLang,
}) {
  if (subtitleTracks.isEmpty) return -1;

  if (showSubtitles) {
    final pref = preferredSubLang.trim();
    if (pref.isEmpty) return -1;
    final matching = subtitleTracks
        .where((t) => LanguageMapper.isMatch(t, pref))
        .toList();
    final full = matching.where((t) => t.kind == SubtitleKind.full).firstOrNull;
    if (full != null) return full.index;
    final cc = matching.where((t) => t.kind == SubtitleKind.cc).firstOrNull;
    if (cc != null) return cc.index;
    return -1;
  }

  final audioLang = activeAudioLang?.trim();
  if (audioLang == null || audioLang.isEmpty) return -1;
  final forced = subtitleTracks
      .where(
        (t) =>
            t.kind == SubtitleKind.forced &&
            LanguageMapper.isMatch(t, audioLang),
      )
      .firstOrNull;
  return forced?.index ?? -1;
}
