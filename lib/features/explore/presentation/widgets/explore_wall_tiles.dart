import 'package:cached_network_image/cached_network_image.dart';
import 'package:cinemuse_app/core/constants/tmdb_image_helper.dart';
import 'package:cinemuse_app/core/presentation/theme/app_theme.dart';
import 'package:cinemuse_app/shared/widgets/dpad_focusable.dart';
import 'package:flutter/material.dart';

/// A wide picture with its name at the bottom (genres, themes, countries)
/// and an optional small [corner] word (a country's code).
class ExplorePictureTile extends StatelessWidget {
  final String label;

  /// A TMDB backdrop path.
  final String picturePath;
  final String? corner;
  final VoidCallback onTap;

  const ExplorePictureTile({
    super.key,
    required this.label,
    required this.picturePath,
    required this.onTap,
    this.corner,
  });

  @override
  Widget build(BuildContext context) {
    final corner = this.corner;
    return DpadFocusable(
      onTap: onTap,
      scale: 1.04,
      borderRadius: AppTheme.radius12,
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: ClipRRect(
          borderRadius: AppTheme.radius12,
          child: Stack(
            fit: StackFit.expand,
            children: [
              const ColoredBox(color: AppTheme.surface),
              CachedNetworkImage(
                imageUrl: TmdbImageHelper.backdropCardUrl(
                  context,
                  picturePath,
                )!,
                fit: BoxFit.cover,
                // The name alone still says what the button is.
                errorWidget: (_, _, _) => const SizedBox.shrink(),
              ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, AppTheme.pictureScrim],
                    stops: [0.3, 1],
                  ),
                ),
              ),
              if (corner != null)
                Positioned(
                  top: 8,
                  right: 10,
                  child: Text(
                    corner,
                    style: DesktopTypography.exploreTileCaption.copyWith(
                      color: AppTheme.textWhite,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              Positioned(
                left: 12,
                right: 12,
                bottom: 10,
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: DesktopTypography.exploreTileLabel,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A service's logo with its name under it; [isPicked] fills it with the
/// brand colour and ticks it (the words sheet).
class ExploreServiceTile extends StatelessWidget {
  final String name;
  final String? logoUrl;
  final VoidCallback onTap;
  final bool isPicked;

  /// Grows a little under the focus or the mouse; off where the buttons
  /// are wide and close (the words sheet), or the grown button and its
  /// focus ring would cover the next ones.
  final bool grows;

  const ExploreServiceTile({
    super.key,
    required this.name,
    required this.logoUrl,
    required this.onTap,
    this.isPicked = false,
    this.grows = true,
  });

  @override
  Widget build(BuildContext context) {
    final logoUrl = this.logoUrl;
    return DpadFocusable(
      onTap: onTap,
      scale: grows ? 1.05 : 1,
      borderRadius: AppTheme.radius12,
      // Passthrough: the tile keeps the width its grid cell gives it.
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(6, 10, 6, 8),
            decoration: _tileDecoration(
              isPicked: isPicked,
              border: AppTheme.borderSubtle,
            ),
            child: Column(
              children: [
                FractionallySizedBox(
                  widthFactor: 0.6,
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: ClipRRect(
                      borderRadius: AppTheme.radiusMd,
                      child: logoUrl == null
                          ? const SizedBox.shrink()
                          : CachedNetworkImage(
                              imageUrl: logoUrl,
                              fit: BoxFit.cover,
                              errorWidget: (_, _, _) => const SizedBox.shrink(),
                            ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: isPicked
                      ? DesktopTypography.exploreTileCaption.copyWith(
                          color: AppTheme.textWhite,
                          fontWeight: FontWeight.w700,
                        )
                      : DesktopTypography.exploreTileCaption,
                ),
              ],
            ),
          ),
          if (isPicked)
            const Positioned(top: 6, left: 6, child: _PickedTick(size: 14)),
        ],
      ),
    );
  }
}

/// A word alone on a button (categories, decades, and the words sheet's
/// choices); [isPicked] fills it with the brand colour and ticks it.
class ExploreTextTile extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final bool isPicked;
  final bool autofocus;

  /// See [ExploreServiceTile.grows].
  final bool grows;

  const ExploreTextTile({
    super.key,
    required this.label,
    required this.onTap,
    this.isPicked = false,
    this.autofocus = false,
    this.grows = true,
  });

  @override
  Widget build(BuildContext context) {
    return DpadFocusable(
      onTap: onTap,
      autofocus: autofocus,
      scale: grows ? 1.05 : 1,
      borderRadius: AppTheme.radius12,
      child: Container(
        // The tick takes its room from the sides, so a long name stays whole.
        padding: EdgeInsets.symmetric(
          horizontal: isPicked ? 6 : 16,
          vertical: 12,
        ),
        decoration: _tileDecoration(
          isPicked: isPicked,
          border: AppTheme.border,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (isPicked) ...[
              const _PickedTick(size: 16),
              const SizedBox(width: 6),
            ],
            Flexible(
              child: Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: DesktopTypography.exploreTileLabel,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A button's box: the surface, or the brand colour once picked.
BoxDecoration _tileDecoration({
  required bool isPicked,
  required Color border,
}) => BoxDecoration(
  color: isPicked ? AppTheme.accent : AppTheme.surface,
  borderRadius: AppTheme.radius12,
  border: Border.all(color: isPicked ? AppTheme.accent : border),
);

class _PickedTick extends StatelessWidget {
  final double size;

  const _PickedTick({required this.size});

  @override
  Widget build(BuildContext context) =>
      Icon(Icons.check, size: size, color: AppTheme.textWhite);
}

/// Rows of [columns] equal buttons; the last row keeps the same widths.
class ExploreTileGrid extends StatelessWidget {
  final int columns;
  final double gap;
  final List<Widget> children;

  const ExploreTileGrid({
    super.key,
    required this.columns,
    required this.gap,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var start = 0; start < children.length; start += columns) ...[
          if (start > 0) SizedBox(height: gap),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = start; i < start + columns; i++) ...[
                if (i > start) SizedBox(width: gap),
                Expanded(
                  child: i < children.length
                      ? children[i]
                      : const SizedBox.shrink(),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }
}
