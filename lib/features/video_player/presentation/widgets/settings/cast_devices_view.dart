import 'dart:async';

import 'package:cinemuse_app/core/error/error_mappers.dart';
import 'package:cinemuse_app/core/presentation/theme/app_theme.dart';
import 'package:cinemuse_app/features/video_player/application/cast_providers.dart';
import 'package:cinemuse_app/features/video_player/application/player_provider.dart';
import 'package:cinemuse_app/features/video_player/domain/cast_models.dart';
import 'package:cinemuse_app/features/video_player/domain/player_models.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/settings/selectable_option_tile.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:cinemuse_app/shared/widgets/error_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Cast device picker displayed inside [PlayerSettingsPanel] so selecting,
/// switching, and disconnecting Cast devices shares the same sheet chrome as
/// Sources and Tracks.
class CastDevicesView extends ConsumerWidget {
  final CinemaPlayerState state;
  final PlayerParams params;

  const CastDevicesView({super.key, required this.state, required this.params});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final currentState =
        ref.watch(playerControllerProvider(params)).value ?? state;
    final activeDevice = currentState.cast?.device;
    final devicesAsync = ref.watch(castDiscoveredDevicesProvider);
    final notifier = ref.read(playerControllerProvider(params).notifier);

    List<CastDeviceInfo> mergeDevices(List<CastDeviceInfo> discovered) {
      if (activeDevice == null) return discovered;
      if (discovered.any((d) => d.id == activeDevice.id)) return discovered;
      return [activeDevice, ...discovered];
    }

    Widget buildDeviceTile(CastDeviceInfo device, int index) {
      final isSelected = activeDevice != null && device.id == activeDevice.id;
      return SelectableOptionTile(
        isSelected: isSelected,
        autofocus: isSelected || (activeDevice == null && index == 0),
        onTap: () {
          if (isSelected) return;
          Navigator.of(context).pop();
          unawaited(notifier.startCasting(device));
        },
        child: Row(
          children: [
            Icon(
              isSelected ? Icons.cast_connected_rounded : Icons.cast_rounded,
              color: isSelected ? AppTheme.accent : AppTheme.textSecondary,
              size: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    device.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppTheme.textWhite,
                      fontWeight: isSelected
                          ? FontWeight.w700
                          : FontWeight.w500,
                      fontSize: 15,
                    ),
                  ),
                  if (device.modelName != null && device.modelName!.isNotEmpty)
                    Text(
                      device.modelName!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppTheme.textMuted,
                        fontSize: 12,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    Widget buildSearchingRow() => Padding(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppTheme.accent,
            ),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              l10n.castSearching,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppTheme.textMuted, fontSize: 13),
            ),
          ),
        ],
      ),
    );

    Widget buildBody() {
      return devicesAsync.when(
        loading: () {
          if (activeDevice == null) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(color: AppTheme.accent),
                  const SizedBox(height: 16),
                  Text(
                    l10n.castSearching,
                    style: const TextStyle(color: AppTheme.textMuted),
                  ),
                ],
              ),
            );
          }
          return ListView(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [buildDeviceTile(activeDevice, 0), buildSearchingRow()],
          );
        },
        error: (error, _) => ListView(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          children: [
            if (activeDevice != null) ...[
              buildDeviceTile(activeDevice, 0),
              const SizedBox(height: 12),
            ],
            ErrorCard(
              error: ref.read(errorMapperProvider).map(error),
              onRetry: () => ref.invalidate(castDiscoveredDevicesProvider),
            ),
          ],
        ),
        data: (discovered) {
          final merged = mergeDevices(discovered);
          if (merged.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppTheme.accent,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    l10n.castSearching,
                    style: const TextStyle(color: AppTheme.textMuted),
                  ),
                ],
              ),
            );
          }
          return ListView(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              for (final (index, device) in merged.indexed)
                buildDeviceTile(device, index),
              if (devicesAsync.isLoading && activeDevice != null)
                buildSearchingRow(),
              const SizedBox(height: 16),
            ],
          );
        },
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: buildBody()),
        if (activeDevice != null) ...[
          const Divider(color: AppTheme.borderSubtle, height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.of(context).pop();
                  unawaited(notifier.stopCasting());
                },
                icon: const Icon(Icons.cast_connected_rounded, size: 18),
                label: Text(l10n.commonStopCasting),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
