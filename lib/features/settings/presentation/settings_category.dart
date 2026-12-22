import 'package:cinemuse_app/core/utils/platform_info.dart';
import 'package:cinemuse_app/features/settings/presentation/widgets/customization_settings.dart';
import 'package:cinemuse_app/features/settings/presentation/widgets/identity_settings.dart';
import 'package:cinemuse_app/features/settings/presentation/widgets/info_update_settings.dart';
import 'package:cinemuse_app/features/settings/presentation/widgets/integrations/integrations_settings.dart';
import 'package:cinemuse_app/features/settings/presentation/widgets/live_tv_settings.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:flutter/material.dart';

/// The Settings categories, in sidebar order (REV-83).
enum SettingsCategory {
  identity(Icons.security),
  customization(Icons.smartphone),
  liveTv(Icons.live_tv),
  integrations(Icons.link),
  infoUpdates(Icons.info_outline);

  const SettingsCategory(this.icon);

  final IconData icon;

  /// Categories supported on the current platform.
  static List<SettingsCategory> get visibleValues => [
    identity,
    customization,
    if (PlatformInfo.supportsLiveTv) liveTv,
    if (PlatformInfo.supportsNativePlayer) integrations,
    if (PlatformInfo.supportsSelfUpdate || PlatformInfo.hasWindowControls)
      infoUpdates,
  ];

  String label(AppLocalizations l10n) => switch (this) {
    identity => l10n.settingsIdentity,
    customization => l10n.settingsCustomization,
    liveTv => l10n.settingsLiveTv,
    integrations => l10n.settingsIntegrations,
    infoUpdates => l10n.settingsInfoUpdates,
  };

  Widget get content => switch (this) {
    identity => const IdentitySettings(),
    customization => const CustomizationSettings(),
    liveTv => const LiveTvSettings(),
    integrations => const IntegrationsSettings(),
    infoUpdates => const InfoUpdateSettings(),
  };
}
