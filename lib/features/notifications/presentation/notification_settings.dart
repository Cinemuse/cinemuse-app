import 'package:cinemuse_app/features/notifications/application/push_settings_notifier.dart';
import 'package:cinemuse_app/features/notifications/domain/push_topic.dart';
import 'package:cinemuse_app/features/notifications/presentation/run_push_change.dart';
import 'package:cinemuse_app/features/settings/presentation/widgets/setting_toggle.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:cinemuse_app/shared/widgets/settings_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The Notifications section: what this device is notified about.
class NotificationSettings extends ConsumerWidget {
  const NotificationSettings({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final settings = ref.watch(pushSettingsProvider);

    Widget row(
      PushTopic topic, {
      required String label,
      required String description,
      required IconData icon,
      bool showDivider = true,
    }) {
      final isOn = settings.topics.contains(topic);
      final isChanging = settings.changing.contains(topic);
      return SettingsToggleTile(
        label: label,
        description: isChanging && !isOn
            ? l10n.settingsNotifyTurningOn
            : description,
        descriptionMaxLines: 2,
        icon: icon,
        showDivider: showDivider,
        value: isOn,
        isBusy: isChanging,
        onChanged: (value) => runPushChange(
          context,
          ref,
          (push) => push.setTopic(topic, isOn: value),
        ),
      );
    }

    return SettingsSection(
      title: l10n.settingsNotifications,
      children: [
        SettingsCard(
          children: [
            row(
              PushTopic.newReleases,
              label: l10n.settingsNotifyReleases,
              description: l10n.settingsNotifyReleasesDesc,
              icon: Icons.event_available,
            ),
            row(
              PushTopic.appUpdates,
              label: l10n.settingsNotifyUpdates,
              description: l10n.settingsNotifyUpdatesDesc,
              icon: Icons.system_update,
              showDivider: false,
            ),
          ],
        ),
      ],
    );
  }
}
