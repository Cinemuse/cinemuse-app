import 'package:cinemuse_app/core/error/error_mappers.dart';
import 'package:cinemuse_app/features/notifications/application/push_settings_notifier.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:cinemuse_app/shared/widgets/app_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Runs [change] and says so when notifications are blocked in the system or
/// the change fails, also if the user has left the page meanwhile. Nothing is
/// awaited before [change]: a browser only asks right inside the tap.
Future<void> runPushChange(
  BuildContext context,
  WidgetRef ref,
  Future<bool> Function(PushSettingsNotifier push) change,
) async {
  final l10n = AppLocalizations.of(context)!;
  // Read before any await: the widget may be gone when the change ends.
  final errorMapper = ref.read(errorMapperProvider);
  final navigatorContext = Navigator.of(context).context;
  String? error;
  try {
    final isAllowed = await change(ref.read(pushSettingsProvider.notifier));
    if (!isAllowed) error = l10n.settingsNotifyBlocked;
  } catch (e) {
    error = l10n.settingsErrorSaving(errorMapper.map(e).message);
  }
  if (error == null || !navigatorContext.mounted) return;
  AppSnackBar.show(navigatorContext, message: error, isError: true);
}
