import 'package:cinemuse_app/core/utils/platform_info.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(() {
    PlatformInfo.setTvForTesting(null);
    PlatformInfo.setWebForTesting(null);
  });
  tearDown(() {
    PlatformInfo.setTvForTesting(null);
    PlatformInfo.setWebForTesting(null);
    debugDefaultTargetPlatformOverride = null;
  });

  group('PlatformInfo', () {
    test('defaults to false for isTV in test environment', () {
      expect(PlatformInfo.isTV, isFalse);
    });

    test('respects setTvForTesting override', () {
      PlatformInfo.setTvForTesting(true);
      expect(PlatformInfo.isTV, isTrue);

      PlatformInfo.setTvForTesting(false);
      expect(PlatformInfo.isTV, isFalse);
    });

    test('reports desktop capabilities on Windows and Linux', () {
      for (final platform in [TargetPlatform.windows, TargetPlatform.linux]) {
        debugDefaultTargetPlatformOverride = platform;
        expect(PlatformInfo.isWeb, isFalse);
        expect(PlatformInfo.isDesktop, isTrue);
        expect(PlatformInfo.isAndroid, isFalse);
        expect(PlatformInfo.hasWindowControls, isTrue);
        expect(PlatformInfo.supportsSelfUpdate, isTrue);
        expect(PlatformInfo.supportsNativePlayer, isTrue);
        expect(PlatformInfo.supportsLocalFiles, isTrue);
        expect(PlatformInfo.supportsCast, isTrue);
        expect(PlatformInfo.supportsOwnPlaylists, isTrue);
        expect(PlatformInfo.supportsSportSchedule, isTrue);
        expect(PlatformInfo.supportsExternalReviews, isTrue);
      }
    });

    test('reports mobile capabilities on Android phone', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      expect(PlatformInfo.isWeb, isFalse);
      expect(PlatformInfo.isDesktop, isFalse);
      expect(PlatformInfo.isAndroid, isTrue);
      expect(PlatformInfo.hasWindowControls, isFalse);
      expect(PlatformInfo.supportsSelfUpdate, isTrue);
      expect(PlatformInfo.supportsNativePlayer, isTrue);
      expect(PlatformInfo.supportsLocalFiles, isTrue);
      expect(PlatformInfo.supportsCast, isTrue);
      expect(PlatformInfo.supportsOwnPlaylists, isTrue);
      expect(PlatformInfo.supportsSportSchedule, isTrue);
      expect(PlatformInfo.supportsExternalReviews, isTrue);
    });

    test('hides cast on Android TV', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      PlatformInfo.setTvForTesting(true);
      expect(PlatformInfo.isTV, isTrue);
      expect(PlatformInfo.hasWindowControls, isFalse);
      expect(PlatformInfo.supportsSelfUpdate, isTrue);
      expect(PlatformInfo.supportsCast, isFalse);
      expect(PlatformInfo.supportsOwnPlaylists, isTrue);
      expect(PlatformInfo.supportsSportSchedule, isTrue);
      expect(PlatformInfo.supportsExternalReviews, isTrue);
    });

    test('reports trimmed capabilities on Web', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      PlatformInfo.setWebForTesting(true);
      PlatformInfo.setTvForTesting(true);
      expect(PlatformInfo.isWeb, isTrue);
      expect(PlatformInfo.isDesktop, isFalse);
      expect(PlatformInfo.isWindows, isFalse);
      expect(PlatformInfo.isLinux, isFalse);
      expect(PlatformInfo.isAndroid, isFalse);
      expect(PlatformInfo.isTV, isFalse);
      expect(PlatformInfo.hasWindowControls, isFalse);
      expect(PlatformInfo.supportsSelfUpdate, isFalse);
      expect(PlatformInfo.supportsNativePlayer, isFalse);
      expect(PlatformInfo.supportsLocalFiles, isFalse);
      expect(PlatformInfo.supportsCast, isFalse);
      expect(PlatformInfo.supportsOwnPlaylists, isFalse);
      expect(PlatformInfo.supportsSportSchedule, isFalse);
      expect(PlatformInfo.supportsExternalReviews, isFalse);
    });
  });
}
