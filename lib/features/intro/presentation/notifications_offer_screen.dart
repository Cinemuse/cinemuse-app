import 'package:cinemuse_app/core/presentation/theme/app_theme.dart';
import 'package:cinemuse_app/features/auth/application/auth_service.dart';
import 'package:cinemuse_app/features/intro/presentation/widgets/intro_notifications_step.dart';
import 'package:cinemuse_app/features/intro/presentation/widgets/intro_route.dart';
import 'package:cinemuse_app/features/intro/presentation/widgets/intro_step_layout.dart';
import 'package:cinemuse_app/features/notifications/application/push_settings_notifier.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The intro's notifications page alone over Home, once per device, for who
/// didn't meet it in the intro there.
class NotificationsOfferScreen extends ConsumerWidget {
  const NotificationsOfferScreen({super.key});

  static Route<void> route() =>
      IntroRoute(page: const NotificationsOfferScreen());

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Signed out from elsewhere: the sign-in page is under this one.
    ref.listen(authProvider.select((user) => user.value == null), (
      _,
      isSignedOut,
    ) {
      if (isSignedOut) Navigator.of(context).pop();
    });
    final l10n = AppLocalizations.of(context)!;
    final push = ref.watch(pushSettingsProvider);
    final isAccepted = push.topics.isNotEmpty || push.changing.isNotEmpty;
    void close() => Navigator.of(context).pop();

    return Scaffold(
      backgroundColor: AppTheme.primary,
      body: SafeArea(
        child: Column(
          children: [
            const Expanded(child: IntroNotificationsStep()),
            IntroButtons(
              children: [
                if (isAccepted)
                  ElevatedButton(
                    onPressed: close,
                    child: Text(l10n.introContinue),
                  )
                else
                  OutlinedButton(
                    onPressed: close,
                    child: Text(l10n.introNotNow),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
