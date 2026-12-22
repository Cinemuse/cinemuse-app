import 'dart:async';

import 'package:cinemuse_app/core/utils/app_logger.dart';
import 'package:cinemuse_app/core/utils/platform_info.dart';
import 'package:flutter/services.dart';

/// Bridges active Cast playback to the Android `CastMediaService` foreground
/// service (`MediaStyle` notification + `MediaSession` remote volume control).
/// No-op on non-Android platforms.
class CastSessionBridge {
  static const String _logTag = 'CastSessionBridge';
  static const String channelName = 'com.cinemuse/cast_session';

  final MethodChannel _channel;
  final bool isSupported;

  void Function()? onPlay;
  void Function()? onPause;
  void Function()? onTogglePlayPause;
  void Function()? onSkipBackward;
  void Function()? onSkipForward;
  void Function()? onPreviousChannel;
  void Function()? onNextChannel;
  void Function()? onStop;
  void Function(Duration position)? onSeek;
  void Function(double level)? onVolumeChanged;

  bool _isActive = false;
  String? _lastSignature;
  Duration? _lastPosition;
  DateTime? _lastSentAt;
  bool _lastIsPlaying = false;

  CastSessionBridge({MethodChannel? channel, bool? isSupported})
    : _channel = channel ?? const MethodChannel(channelName),
      isSupported = isSupported ?? PlatformInfo.isAndroid {
    if (this.isSupported) {
      _channel.setMethodCallHandler(_handleCall);
    }
  }

  Future<dynamic> _handleCall(MethodCall call) async {
    if (call.method != 'onAction') return null;
    final args = call.arguments;
    if (args is! Map) return null;
    final action = args['action'] as String?;
    switch (action) {
      case 'play':
        onPlay?.call();
      case 'pause':
        onPause?.call();
      case 'togglePlayPause':
        onTogglePlayPause?.call();
      case 'skipBackward':
        onSkipBackward?.call();
      case 'skipForward':
        onSkipForward?.call();
      case 'previousChannel':
        onPreviousChannel?.call();
      case 'nextChannel':
        onNextChannel?.call();
      case 'stop':
        onStop?.call();
      case 'seek':
        final posMs = (args['positionMs'] as num?)?.toInt();
        if (posMs != null) {
          onSeek?.call(Duration(milliseconds: posMs < 0 ? 0 : posMs));
        }
      case 'setVolume':
        final volume = (args['volume'] as num?)?.toDouble();
        if (volume != null) {
          onVolumeChanged?.call(volume.clamp(0.0, 1.0));
        }
    }
    return null;
  }

  Future<void> startOrUpdate({
    required String title,
    String? subtitle,
    required String deviceName,
    String? imageUrl,
    required bool isPlaying,
    required bool isBuffering,
    required bool isLive,
    required Duration position,
    required Duration duration,
    required double volumeLevel,
    required bool isMuted,
    String? castingStatus,
    String? playLabel,
    String? pauseLabel,
    String? stopLabel,
    String? prevLabel,
    String? nextLabel,
  }) async {
    if (!isSupported) return;

    final volumeStep = isMuted ? 0 : (volumeLevel * 20).round().clamp(0, 20);
    final signature = [
      title,
      subtitle ?? '',
      deviceName,
      castingStatus ?? '',
      imageUrl ?? '',
      isPlaying,
      isBuffering,
      isLive,
      duration.inSeconds,
      volumeStep,
      isMuted,
    ].join('|');

    final now = DateTime.now();
    var needsUpdate = !_isActive || signature != _lastSignature;
    if (!needsUpdate &&
        !isLive &&
        _lastPosition != null &&
        _lastSentAt != null) {
      final expected = _lastIsPlaying
          ? _lastPosition! + now.difference(_lastSentAt!)
          : _lastPosition!;
      if ((position - expected).abs() > const Duration(seconds: 3)) {
        needsUpdate = true;
      }
    }
    if (!needsUpdate) return;

    _isActive = true;
    _lastSignature = signature;
    _lastPosition = position;
    _lastSentAt = now;
    _lastIsPlaying = isPlaying;

    try {
      await _channel.invokeMethod<void>('startOrUpdate', {
        'title': title,
        'subtitle': subtitle,
        'deviceName': deviceName,
        'imageUrl': imageUrl,
        'isPlaying': isPlaying,
        'isBuffering': isBuffering,
        'isLive': isLive,
        'positionMs': position.inMilliseconds,
        'durationMs': duration.inMilliseconds,
        'volumeLevel': volumeLevel,
        'isMuted': isMuted,
        'castingStatus': castingStatus,
        'playLabel': playLabel,
        'pauseLabel': pauseLabel,
        'stopLabel': stopLabel,
        'prevLabel': prevLabel,
        'nextLabel': nextLabel,
      });
    } catch (e) {
      AppLogger.warn(_logTag, 'Failed to update cast notification', error: e);
    }
  }

  Future<void> stop() async {
    if (!isSupported) return;
    final wasActive = _isActive;
    _isActive = false;
    _lastSignature = null;
    _lastPosition = null;
    _lastSentAt = null;
    _lastIsPlaying = false;
    if (!wasActive) return;

    try {
      await _channel.invokeMethod<void>('stop');
    } catch (e) {
      AppLogger.warn(_logTag, 'Failed to stop cast notification', error: e);
    }
  }

  void dispose() {
    onPlay = null;
    onPause = null;
    onTogglePlayPause = null;
    onSkipBackward = null;
    onSkipForward = null;
    onPreviousChannel = null;
    onNextChannel = null;
    onStop = null;
    onSeek = null;
    onVolumeChanged = null;
    if (isSupported) {
      _channel.setMethodCallHandler(null);
      if (_isActive) {
        unawaited(stop());
      }
    }
  }
}
