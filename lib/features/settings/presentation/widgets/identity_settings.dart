import 'package:cinemuse_app/core/presentation/theme/app_theme.dart';
import 'package:cinemuse_app/core/utils/platform_info.dart';
import 'package:cinemuse_app/features/auth/application/auth_service.dart';
import 'package:cinemuse_app/features/navigation/application/nav_providers.dart';
import 'package:cinemuse_app/features/navigation/domain/web_route.dart';
import 'package:cinemuse_app/features/settings/application/settings_service.dart';
import 'package:cinemuse_app/features/settings/presentation/widgets/setting_input.dart';
import 'package:cinemuse_app/shared/widgets/settings_widgets.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The Identity category: the display name, Log out and, on the Web, the way
/// to the app downloads.
class IdentitySettings extends ConsumerWidget {
  const IdentitySettings({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final userSettings = ref.watch(settingsProvider);
    final settingsNotifier = ref.read(settingsProvider.notifier);

    return SettingsSection(
      title: l10n.settingsIdentity,
      description: l10n.settingsIdentityDesc,
      children: [
        SettingsCard(
          children: [
            SettingInput(
              label: l10n.settingsDisplayName,
              description: l10n.settingsDisplayNameDesc,
              value: userSettings.displayName,
              placeholder: l10n.settingsEnterName,
              // SettingInput shows its own error, so it needs the throw.
              onSave: (val) => settingsNotifier.updateSettings(
                (s) => s.copyWith(displayName: val),
              ),
            ),
            const SizedBox(height: 16),
            if (PlatformInfo.isWeb)
              SettingsTile(
                label: l10n.webDownloadApp,
                description: l10n.webDownloadAppDesc,
                icon: Icons.download_rounded,
                onTap: () => ref.read(leaveToWebPageProvider)(
                  AppWebRoute.downloadPagePath,
                ),
              ),
            SettingsTile(
              label: l10n.settingsLogout,
              icon: Icons.logout_rounded,
              color: AppTheme.error,
              showDivider: false,
              onTap: () => ref.read(authProvider.notifier).signOut(),
            ),
          ],
        ),
      ],
    );
  }
}
