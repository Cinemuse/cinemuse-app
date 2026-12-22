import 'package:cinemuse_app/core/network/network_providers.dart';
import 'package:cinemuse_app/core/utils/platform_info.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() => PlatformInfo.setWebForTesting(null));

  test('includes User-Agent header on native platforms', () {
    PlatformInfo.setWebForTesting(false);
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final dio = container.read(dioProvider);
    expect(dio.options.headers['User-Agent'], browserUserAgent);
  });

  test('omits User-Agent header on Web', () {
    PlatformInfo.setWebForTesting(true);
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final dio = container.read(dioProvider);
    expect(
      dio.options.headers.keys.map((k) => k.toLowerCase()),
      isNot(contains('user-agent')),
    );
  });
}
