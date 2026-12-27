import 'dart:async';

import 'package:cinemuse_app/core/presentation/theme/app_theme.dart';
import 'package:cinemuse_app/features/intro/presentation/widgets/intro_step_layout.dart';
import 'package:cinemuse_app/features/notifications/application/push_settings_notifier.dart';
import 'package:cinemuse_app/features/notifications/presentation/run_push_change.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The page that offers to turn this device's notifications on: one of the
/// intro's, or alone over Home.
class IntroNotificationsStep extends ConsumerStatefulWidget {
  const IntroNotificationsStep({super.key});

  @override
  ConsumerState<IntroNotificationsStep> createState() =>
      _IntroNotificationsStepState();
}

class _IntroNotificationsStepState
    extends ConsumerState<IntroNotificationsStep> {
  @override
  void initState() {
    super.initState();
    // Handles its own error; the page doesn't wait for it.
    unawaited(ref.read(pushSettingsProvider.notifier).markPageSeen());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final push = ref.watch(pushSettingsProvider);
    final isBusy = push.changing.isNotEmpty;
    return IntroStepLayout(
      children: [
        const Icon(
          Icons.notifications_active_outlined,
          color: AppTheme.accent,
          size: 56,
        ),
        const SizedBox(height: 20),
        IntroHeading(
          title: l10n.introNotifyTitle,
          description: l10n.introNotifyDesc,
        ),
        const SizedBox(height: 20),
        if (push.topics.isNotEmpty && !isBusy)
          Row(
            children: [
              const Icon(Icons.check_circle, color: AppTheme.accent, size: 24),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  l10n.introNotifyOn,
                  style: DesktopTypography.exploreTileLabel,
                ),
              ),
            ],
          )
        else
          ElevatedButton.icon(
            autofocus: true,
            // Not disabled while it works: that would lose the focus.
            onPressed: isBusy ? () {} : _turnOn,
            icon: isBusy
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppTheme.textWhite,
                    ),
                  )
                : const Icon(Icons.notifications_outlined, size: 20),
            label: Text(l10n.introNotifyTurnOn),
          ),
        const SizedBox(height: 16),
        IntroNote(isBusy ? l10n.settingsNotifyTurningOn : l10n.introNotifyNote),
      ],
    );
  }

  Future<void> _turnOn() =>
      runPushChange(context, ref, (push) => push.turnOnAll());
}
