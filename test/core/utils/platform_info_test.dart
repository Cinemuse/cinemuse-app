import 'package:cinemuse_app/core/utils/platform_info.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(() => PlatformInfo.setTvForTesting(null));
  tearDown(() {
    PlatformInfo.setTvForTesting(null);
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
        expect(PlatformInfo.isDesktop, isTrue);
        expect(PlatformInfo.isAndroid, isFalse);
        expect(PlatformInfo.hasWindowControls, isTrue);
        expect(PlatformInfo.supportsSelfUpdate, isTrue);
        expect(PlatformInfo.supportsNativePlayer, isTrue);
        expect(PlatformInfo.supportsLocalFiles, isTrue);
        expect(PlatformInfo.supportsCast, isTrue);
      }
    });

    test('reports mobile capabilities on Android phone', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      expect(PlatformInfo.isDesktop, isFalse);
      expect(PlatformInfo.isAndroid, isTrue);
      expect(PlatformInfo.hasWindowControls, isFalse);
      expect(PlatformInfo.supportsSelfUpdate, isTrue);
      expect(PlatformInfo.supportsNativePlayer, isTrue);
      expect(PlatformInfo.supportsLocalFiles, isTrue);
      expect(PlatformInfo.supportsCast, isTrue);
    });

    test('hides cast on Android TV', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      PlatformInfo.setTvForTesting(true);
      expect(PlatformInfo.isTV, isTrue);
      expect(PlatformInfo.hasWindowControls, isFalse);
      expect(PlatformInfo.supportsSelfUpdate, isTrue);
      expect(PlatformInfo.supportsCast, isFalse);
    });
  });
}
