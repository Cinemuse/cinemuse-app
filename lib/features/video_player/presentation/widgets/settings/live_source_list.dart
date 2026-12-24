import 'package:cinemuse_app/core/presentation/theme/app_theme.dart';
import 'package:cinemuse_app/features/live_tv/domain/stream_link.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:flutter/material.dart';

import 'selectable_option_tile.dart';
import 'settings_headers.dart';

/// A live channel's sources, the one playing marked.
class LiveSourceList extends StatelessWidget {
  final List<StreamLink> links;
  final StreamLink? active;
  final ValueChanged<StreamLink> onPick;

  const LiveSourceList({
    super.key,
    required this.links,
    required this.active,
    required this.onPick,
  });

  @override
  Widget build(BuildContext context) {
    final activeUrl = active?.url;
    final hasActive = links.any((l) => l.url == activeUrl);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        SettingsSectionTitle(AppLocalizations.of(context)!.playerLiveSources),
        for (final (index, link) in links.indexed)
          _LiveSourceTile(
            link: link,
            isActive: link.url == activeUrl,
            autofocus: link.url == activeUrl || (!hasActive && index == 0),
            onTap: () => onPick(link),
          ),
      ],
    );
  }
}

class _LiveSourceTile extends StatelessWidget {
  final StreamLink link;
  final bool isActive;
  final bool autofocus;
  final VoidCallback onTap;

  const _LiveSourceTile({
    required this.link,
    required this.isActive,
    required this.autofocus,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SelectableOptionTile(
      isSelected: isActive,
      autofocus: autofocus,
      onTap: onTap,
      child: Text(
        link.displayProvider,
        style: TextStyle(
          color: isActive
              ? AppTheme.textWhite
              : AppTheme.textWhite.withValues(alpha: 0.9),
          fontSize: 14,
          fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
        ),
      ),
    );
  }
}
