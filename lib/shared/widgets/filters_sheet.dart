import 'package:cinemuse_app/core/presentation/theme/app_theme.dart';
import 'package:cinemuse_app/core/presentation/theme/breakpoints.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:cinemuse_app/shared/widgets/app_bottom_sheet.dart';
import 'package:flutter/material.dart';

/// A filter sheet: its title with "Clear", the rows, and the button that
/// closes it, beside "Clear" or, on a phone, under the rows. The rows are
/// `SettingsArrowTile`s and `SettingsChoiceTile`s, applied at once.
class FiltersSheet extends StatelessWidget {
  final String title;

  /// Null while there is nothing to clear.
  final VoidCallback? onClear;
  final Widget showButton;
  final List<Widget> children;

  const FiltersSheet({
    super.key,
    required this.title,
    required this.onClear,
    required this.showButton,
    required this.children,
  });

  /// Opens [sheet], a widget that builds a [FiltersSheet].
  static Future<void> show(BuildContext context, Widget sheet) =>
      AppBottomSheet.show(
        context: context,
        // A few short rows: a full TV width would set them far apart.
        constraints: const BoxConstraints(maxWidth: 720),
        child: AppBottomSheet(child: sheet),
      );

  @override
  Widget build(BuildContext context) {
    final isCompact = Breakpoints.isCompact(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        isCompact ? 8 : 24,
        0,
        isCompact ? 8 : 24,
        isCompact ? 16 : 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(child: Text(title, style: DesktopTypography.subtitle)),
                TextButton(
                  onPressed: onClear,
                  child: Text(
                    AppLocalizations.of(context)!.exploreClearMoreFilters,
                  ),
                ),
                if (!isCompact) ...[const SizedBox(width: 16), showButton],
              ],
            ),
          ),
          const SizedBox(height: 8),
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              ),
            ),
          ),
          if (isCompact)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: showButton,
            ),
        ],
      ),
    );
  }
}

/// A filter sheet's main button: closes it and says how many titles the
/// choices leave, or, in the warning colour, that they leave none.
class FiltersShowButton extends StatelessWidget {
  final String label;
  final bool isEmpty;

  const FiltersShowButton({
    super.key,
    required this.label,
    required this.isEmpty,
  });

  @override
  Widget build(BuildContext context) => isEmpty
      ? ElevatedButton(
          onPressed: null,
          child: Text(
            AppLocalizations.of(context)!.exploreNothingFound,
            style: const TextStyle(color: AppTheme.warning),
          ),
        )
      : ElevatedButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(label),
        );
}
