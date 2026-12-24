import 'dart:async';

import 'package:cinemuse_app/core/data/server_addresses_model.dart';
import 'package:cinemuse_app/core/data/server_addresses_repository.dart';
import 'package:cinemuse_app/core/utils/platform_info.dart';
import 'package:cinemuse_app/features/live_tv/data/live_link_resolver.dart';
import 'package:cinemuse_app/features/video_player/data/cast/cast_discovery_service.dart';
import 'package:cinemuse_app/features/video_player/domain/cast_models.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Live stream of Cast devices discovered on the local network via mDNS.
final castDiscoveredDevicesProvider =
    StreamProvider.autoDispose<List<CastDeviceInfo>>((ref) {
      final service = CastDiscoveryService();
      final controller = StreamController<List<CastDeviceInfo>>();
      final sub = service.devices.listen(
        controller.add,
        onError: controller.addError,
      );
      unawaited(service.start());
      ref.onDispose(() {
        unawaited(sub.cancel());
        unawaited(service.stop());
        unawaited(controller.close());
      });
      return controller.stream;
    });

/// Resolves broadcaster lookup URLs into playable live stream URLs.
final liveLinkResolverProvider = Provider.autoDispose<LiveLinkResolver>(
  (ref) => LiveLinkResolver(
    raiHelper: PlatformInfo.isWeb
        ? () async => (await ref.read(
            serverAddressesProvider.future,
          )).baseUrl(ServerAddress.webManifestProxy)
        : null,
  ),
);
