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

/// A service's logo with its name under it.
class ExploreServiceTile extends StatelessWidget {
  final String name;
  final String? logoUrl;
  final VoidCallback onTap;

  const ExploreServiceTile({
    super.key,
    required this.name,
    required this.logoUrl,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final logoUrl = this.logoUrl;
    return DpadFocusable(
      onTap: onTap,
      scale: 1.05,
      borderRadius: AppTheme.radius12,
      child: Container(
        padding: const EdgeInsets.fromLTRB(6, 10, 6, 8),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: AppTheme.radius12,
          border: Border.all(color: AppTheme.borderSubtle),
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
              style: DesktopTypography.exploreTileCaption,
            ),
          ],
        ),
      ),
    );
  }
}

/// A word alone on a button (categories, decades).
class ExploreTextTile extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const ExploreTextTile({super.key, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return DpadFocusable(
      onTap: onTap,
      scale: 1.05,
      borderRadius: AppTheme.radius12,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: AppTheme.radius12,
          border: Border.all(color: AppTheme.border),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: DesktopTypography.exploreTileLabel,
        ),
      ),
    );
  }
}
