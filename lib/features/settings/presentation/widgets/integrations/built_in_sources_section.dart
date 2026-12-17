import 'package:cinemuse_app/core/data/remote_source_model.dart';
import 'package:cinemuse_app/core/data/remote_sources_repository.dart';
import 'package:cinemuse_app/core/data/server_addresses_model.dart';
import 'package:cinemuse_app/core/data/server_addresses_repository.dart';
import 'package:cinemuse_app/core/error/error_mappers.dart';
import 'package:cinemuse_app/core/presentation/theme/app_theme.dart';
import 'package:cinemuse_app/features/settings/application/settings_service.dart';
import 'package:cinemuse_app/features/settings/presentation/widgets/save_settings.dart';
import 'package:cinemuse_app/features/settings/presentation/widgets/setting_toggle.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:cinemuse_app/shared/widgets/app_snackbar.dart';
import 'package:cinemuse_app/shared/widgets/settings_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';

/// The app's own sources: the anime torrent feed (needs debrid) and the
/// server-hosted remote stream scripts. Their names come from the server's
/// list.
class BuiltInSourcesSection extends ConsumerStatefulWidget {
  const BuiltInSourcesSection({super.key});

  @override
  ConsumerState<BuiltInSourcesSection> createState() =>
      _BuiltInSourcesSectionState();
}

class _BuiltInSourcesSectionState extends ConsumerState<BuiltInSourcesSection> {
  bool _refreshing = false;

  Future<void> _refreshSources() async {
    if (_refreshing) return;
    final l10n = AppLocalizations.of(context)!;
    final errorMapper = ref.read(errorMapperProvider);
    setState(() => _refreshing = true);
    try {
      ref.invalidate(serverAddressesProvider);
      ref.invalidate(remoteSourcesProvider);
      await Future.wait([
        ref.read(serverAddressesProvider.future),
        ref.read(remoteSourcesProvider.future),
      ]);
      if (!mounted) return;
      AppSnackBar.show(context, message: l10n.settingsSourcesRefreshed);
    } catch (e) {
      if (!mounted) return;
      AppSnackBar.show(
        context,
        message: errorMapper.map(e).message,
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final save = settingsSaver(context, ref);
    final l10n = AppLocalizations.of(context)!;
    final settings = ref.watch(settingsProvider);
    final names =
        ref.watch(serverAddressesProvider).value ?? ServerAddresses.empty;
    final remoteSources =
        (ref.watch(remoteSourcesProvider).value ?? RemoteSources.empty)
            .enabledByKind(RemoteSource.kindStream);
    final torrentFeed = names.name(ServerAddress.animeTorrents);

    return SettingsSection(
      title: l10n.settingsNativeIntegrations,
      children: [
        SettingsCard(
          children: [
            SettingsToggleTile(
              label: l10n.settingsEnableSource(torrentFeed),
              description: l10n.settingsAnimeTorrentsDesc,
              icon: LucideIcons.zap,
              showDivider: settings.hasDebrid,
              value: settings.isAnimeTorrentsActive,
              onChanged: settings.hasDebrid
                  ? (val) => save((s) => s.copyWith(enableAnimeTorrents: val))
                  : null,
            ),
            // Under its own tile: only the torrent feed needs debrid.
            if (!settings.hasDebrid) ...[
              _NeedsDebridWarning(torrentFeed),
              Divider(
                height: 1,
                thickness: 1,
                color: Colors.white.withValues(alpha: 0.05),
                indent: 52,
              ),
            ],
            for (final source in remoteSources)
              SettingsToggleTile(
                label: l10n.settingsEnableSource(source.displayName),
                description: source.isAnimeOnly
                    ? l10n.settingsEnableBuiltInAnimeDesc
                    : l10n.settingsMovieSiteDesc,
                icon: LucideIcons.playCircle,
                value: settings.isRemoteSourceEnabled(source.addressKey),
                onChanged: (val) =>
                    save((s) => s.toggleRemoteSource(source.addressKey, val)),
              ),
            SettingsTile(
              label: l10n.settingsRefreshSources,
              description: l10n.settingsRefreshSourcesDesc,
              icon: LucideIcons.refreshCw,
              showDivider: false,
              trailing: _refreshing
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : null,
              onTap: _refreshing ? null : _refreshSources,
            ),
          ],
        ),
      ],
    );
  }
}

class _NeedsDebridWarning extends StatelessWidget {
  final String torrentFeed;

  const _NeedsDebridWarning(this.torrentFeed);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Row(
        children: [
          const Icon(
            Icons.warning_amber_rounded,
            size: 16,
            color: AppTheme.warning,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              AppLocalizations.of(
                context,
              )!.settingsAnimeTorrentsNeedDebrid(torrentFeed),
              style: const TextStyle(
                color: AppTheme.warning,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
