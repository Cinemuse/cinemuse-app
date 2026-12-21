import 'package:cinemuse_app/core/error/error_mappers.dart';
import 'package:cinemuse_app/core/presentation/theme/app_theme.dart';
import 'package:cinemuse_app/features/video_player/application/cast_providers.dart';
import 'package:cinemuse_app/features/video_player/domain/cast_models.dart';
import 'package:cinemuse_app/features/video_player/presentation/widgets/settings/selectable_option_tile.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:cinemuse_app/shared/widgets/error_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Dialog that streams live mDNS-discovered Cast devices on the local network.
class CastDeviceSelector extends ConsumerWidget {
  const CastDeviceSelector({super.key});

  static Future<CastDeviceInfo?> show(BuildContext context) {
    return showDialog<CastDeviceInfo>(
      context: context,
      builder: (_) => const CastDeviceSelector(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final devicesAsync = ref.watch(castDiscoveredDevicesProvider);

    return AlertDialog(
      backgroundColor: AppTheme.surface,
      title: Text(
        l10n.castConnectDevice,
        style: const TextStyle(color: AppTheme.textWhite),
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: devicesAsync.when(
          loading: () => Column(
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
          error: (error, _) => ErrorCard(
            error: ref.read(errorMapperProvider).map(error),
            onRetry: () => ref.invalidate(castDiscoveredDevicesProvider),
          ),
          data: (devices) {
            if (devices.isEmpty) {
              return Column(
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
              );
            }
            return ListView.builder(
              shrinkWrap: true,
              itemCount: devices.length,
              itemBuilder: (context, index) {
                final device = devices[index];
                return SelectableOptionTile(
                  isSelected: false,
                  autofocus: index == 0,
                  onTap: () => Navigator.of(context).pop(device),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.cast_rounded,
                        color: AppTheme.textWhite,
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
                              style: const TextStyle(
                                color: AppTheme.textWhite,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            if (device.modelName != null)
                              Text(
                                device.modelName!,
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
              },
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(
            l10n.commonCancel,
            style: const TextStyle(color: AppTheme.accent),
          ),
        ),
        TextButton(
          onPressed: () => ref.invalidate(castDiscoveredDevicesProvider),
          child: Text(
            l10n.castRefresh,
            style: const TextStyle(color: AppTheme.accent),
          ),
        ),
      ],
    );
  }
}
