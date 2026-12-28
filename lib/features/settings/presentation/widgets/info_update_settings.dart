import 'package:cinemuse_app/core/presentation/theme/app_theme.dart';
import 'package:cinemuse_app/core/services/system/app_full_screen.dart';
import 'package:cinemuse_app/core/utils/platform_info.dart';
import 'package:cinemuse_app/features/problem_report/presentation/problem_report_sheet.dart';
import 'package:cinemuse_app/shared/widgets/settings_widgets.dart';
import 'package:cinemuse_app/features/updates/application/update_required_provider.dart';
import 'package:cinemuse_app/features/updates/application/update_service.dart';
import 'package:cinemuse_app/features/updates/domain/release_notes.dart';
import 'package:cinemuse_app/features/updates/domain/update_state.dart';
import 'package:cinemuse_app/features/updates/presentation/release_notes_list.dart';
import 'package:cinemuse_app/features/updates/presentation/update_error_message.dart';
import 'package:cinemuse_app/features/updates/presentation/update_progress.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:cinemuse_app/shared/widgets/app_snackbar.dart';
import 'package:cinemuse_app/shared/widgets/dpad_focusable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The Info & updates category: the installed version, a new one with
/// Update now (then the download) and its notes, Check for updates, and
/// Report a problem. On the Web, where a page reload is the update, only the
/// version and Report a problem.
class InfoUpdateSettings extends ConsumerWidget {
  const InfoUpdateSettings({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final state = ref.watch(updateProvider);
    final hasUpdate = ref.watch(hasUpdateProvider);
    final notes = state.releaseNotes;
    final isWeb = PlatformInfo.isWeb;

    return SettingsSection(
      title: isWeb ? l10n.settingsInfoWeb : l10n.settingsInfoUpdates,
      description: isWeb
          ? l10n.settingsInfoWebDesc
          : l10n.settingsInfoUpdatesDesc,
      children: [
        if (isWeb)
          const SettingsCard(children: [_WebVersionRow()])
        else
          SettingsCard(
            children: [
              _VersionRow(
                label: l10n.updateInstalledVersion,
                version: state.currentVersion ?? '–',
              ),
              if (hasUpdate) ...[
                const SizedBox(height: 12),
                _VersionRow(
                  label: l10n.updateNewVersion,
                  version: state.latestVersionLabel!,
                  isNew: true,
                ),
              ],
              const SizedBox(height: 20),
              _UpdateActions(state: state, hasUpdate: hasUpdate),
            ],
          ),
        if (PlatformInfo.supportsProblemReports)
          SettingsCard(
            children: [
              SettingsTile(
                label: l10n.reportProblem,
                description: l10n.reportProblemDesc,
                descriptionMaxLines: 2,
                icon: Icons.feedback_outlined,
                showDivider: false,
                onTap: () => ProblemReportSheet.show(context),
              ),
            ],
          ),
        if (hasUpdate && notes.isNotEmpty) _ReleaseNotesCard(notes: notes),
        // In full screen, or on a TV with a remote, there's no window
        // button to close it with.
        if (PlatformInfo.hasWindowControls)
          SettingsCard(
            children: [
              SettingsTile(
                label: l10n.settingsCloseApp,
                description: l10n.settingsCloseAppDesc,
                icon: Icons.power_settings_new,
                showDivider: false,
                onTap: () => ref.read(appWindowProvider).close(),
              ),
            ],
          ),
      ],
    );
  }
}

/// The Web never checks for updates, so its version comes from the page
/// itself, not from the update state.
class _WebVersionRow extends ConsumerWidget {
  const _WebVersionRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) => _VersionRow(
    label: AppLocalizations.of(context)!.settingsInfoWebVersion,
    version: ref.watch(installedVersionProvider).value?.version ?? '–',
  );
}

class _VersionRow extends StatelessWidget {
  final String label;
  final String version;
  final bool isNew;

  const _VersionRow({
    required this.label,
    required this.version,
    this.isNew = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(color: AppTheme.textMuted, fontSize: 15),
          ),
        ),
        Text(
          version,
          style: TextStyle(
            color: isNew ? AppTheme.accent : Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

/// The download while it runs; otherwise the last check's outcome (or its
/// error), Update now when a new version is out, and Check for updates.
class _UpdateActions extends ConsumerWidget {
  final UpdateState state;
  final bool hasUpdate;

  const _UpdateActions({required this.state, required this.hasUpdate});

  Future<void> _check(BuildContext context, WidgetRef ref) async {
    await ref.read(updateProvider.notifier).checkForUpdates();
    if (!context.mounted) return;
    final checked = ref.read(updateProvider);
    if (checked.status != UpdateStatus.error) return;
    AppSnackBar.show(
      context,
      message: updateErrorMessage(AppLocalizations.of(context)!, checked),
      isError: true,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final status = state.status;
    if (status == UpdateStatus.downloading ||
        status == UpdateStatus.readyToInstall) {
      return const UpdateProgress();
    }
    final isChecking = status == UpdateStatus.checking;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (status == UpdateStatus.error)
          _StatusLine(
            icon: Icons.error_outline,
            text: updateErrorMessage(l10n, state),
            color: AppTheme.error,
          )
        else if (isChecking)
          _StatusLine(text: l10n.updateChecking, color: AppTheme.textMuted)
        else if (status == UpdateStatus.upToDate)
          _StatusLine(
            icon: Icons.check_circle_outline,
            text: l10n.updateUpToDate,
            color: AppTheme.success,
          ),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            if (hasUpdate)
              ElevatedButton.icon(
                onPressed: () =>
                    ref.read(updateProvider.notifier).startUpdate(),
                icon: const Icon(Icons.system_update_alt, size: 18),
                label: Text(l10n.updateNow),
              ),
            OutlinedButton.icon(
              onPressed: isChecking ? null : () => _check(context, ref),
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: Text(l10n.updateCheck),
            ),
          ],
        ),
      ],
    );
  }
}

/// One line above the buttons: an icon, or a spinner while checking.
class _StatusLine extends StatelessWidget {
  final IconData? icon;
  final String text;
  final Color color;

  const _StatusLine({this.icon, required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    final icon = this.icon;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          if (icon != null)
            Icon(icon, color: color, size: 20)
          else
            SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2, color: color),
            ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(text, style: TextStyle(color: color)),
          ),
        ],
      ),
    );
  }
}

/// The new versions' notes. It takes the focus with nothing to press, so
/// the remote's Down scrolls to it.
class _ReleaseNotesCard extends StatelessWidget {
  final List<ReleaseNotes> notes;

  const _ReleaseNotesCard({required this.notes});

  @override
  Widget build(BuildContext context) {
    // The card's usual gap below goes outside the ring: inside, the ring
    // would sit away from the card.
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: DpadFocusable(
        borderRadius: BorderRadius.circular(16),
        child: SettingsCard(
          margin: EdgeInsets.zero,
          children: [ReleaseNotesList(notes: notes)],
        ),
      ),
    );
  }
}
