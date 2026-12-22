import 'package:cinemuse_app/core/data/server_addresses_model.dart';
import 'package:cinemuse_app/core/utils/app_logger.dart';
import 'package:cinemuse_app/features/updates/domain/update_state.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final updateProvider = NotifierProvider<UpdateNotifier, UpdateState>(
  UpdateNotifier.new,
);

/// In-app self-updates are unavailable on Web.
final updatesShownProvider = Provider.autoDispose<bool>((ref) => false);

final hasUpdateProvider = Provider.autoDispose<bool>((ref) => false);

class UpdateNotifier extends Notifier<UpdateState> {
  @override
  UpdateState build() => UpdateState(status: UpdateStatus.initial);

  Future<void> checkForUpdates() async {}

  void cancelUpdate() {}

  Future<void> startUpdate() async {}
}

@visibleForTesting
String? linuxUpdateUrl(List<dynamic> assets) => null;

@visibleForTesting
String releasesRepo(ServerAddresses addresses) {
  final fromList = addresses.baseUrl(ServerAddress.updateRepo)!;
  final uri = Uri.parse(fromList);
  final isRepo =
      uri.scheme == 'https' &&
      uri.host == 'api.github.com' &&
      uri.pathSegments.length == 3 &&
      uri.pathSegments.first == 'repos' &&
      !uri.hasQuery &&
      !uri.hasFragment;
  if (isRepo) return fromList;
  AppLogger.warn('UpdateService', 'Update address is not a GitHub repo');
  return ServerAddress.updateRepo.builtIn!;
}
