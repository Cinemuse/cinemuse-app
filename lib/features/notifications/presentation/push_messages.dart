import 'dart:async';

import 'package:cinemuse_app/features/notifications/application/push_settings_notifier.dart';
import 'package:cinemuse_app/features/notifications/domain/push_message.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:cinemuse_app/shared/widgets/app_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Opens the page of a tapped notification, and shows one that arrives while
/// the app is open as a short message at the bottom.
class PushMessages extends ConsumerStatefulWidget {
  /// Gets the page's path, e.g. `/tv/1396`.
  final ValueChanged<String> onOpen;
  final Widget child;

  const PushMessages({super.key, required this.onOpen, required this.child});

  @override
  ConsumerState<PushMessages> createState() => _PushMessagesState();
}

class _PushMessagesState extends ConsumerState<PushMessages> {
  late final StreamSubscription<String> _opened;
  late final StreamSubscription<PushMessage> _arrived;

  @override
  void initState() {
    super.initState();
    // Before the switches load (in build): that starts Firebase, which then
    // hands over the tap that opened the app.
    _opened = ref
        .read(pushOpenedPathsProvider)
        .listen((path) => widget.onOpen(path));
    _arrived = ref.read(pushArrivedProvider).listen(_show);
  }

  @override
  void dispose() {
    unawaited(_opened.cancel()); // nothing waits for it
    unawaited(_arrived.cancel());
    super.dispose();
  }

  void _show(PushMessage message) {
    if (!mounted) return;
    AppSnackBar.show(
      context,
      message: '${message.title}: ${message.body}',
      actionLabel: AppLocalizations.of(context)!.notificationOpen,
      onAction: () => widget.onOpen(message.path),
      duration: const Duration(seconds: 8),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Only keeps it running: it refreshes the device on the server.
    ref.listen(pushSettingsProvider, (_, _) {});
    return widget.child;
  }
}
