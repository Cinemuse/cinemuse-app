import 'package:cached_network_image/cached_network_image.dart';
import 'package:cinemuse_app/core/constants/tmdb_image_helper.dart';
import 'package:cinemuse_app/core/presentation/theme/app_theme.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:cinemuse_app/shared/widgets/dpad_focusable.dart';
import 'package:flutter/material.dart';

/// A poster that a press marks as loved, with a heart big enough to see
/// from the sofa.
class IntroPoster extends StatelessWidget {
  final String title;
  final String? posterPath;
  final bool isLoved;
  final bool autofocus;
  final VoidCallback onTap;

  const IntroPoster({
    super.key,
    required this.title,
    required this.posterPath,
    required this.isLoved,
    required this.onTap,
    this.autofocus = false,
  });

  @override
  Widget build(BuildContext context) {
    final imageUrl = TmdbImageHelper.posterUrl(context, posterPath);
    final name = Center(
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Text(
          title,
          textAlign: TextAlign.center,
          maxLines: 4,
          overflow: TextOverflow.ellipsis,
          style: DesktopTypography.exploreTileCaption,
        ),
      ),
    );
    return Semantics(
      button: true,
      label: title,
      child: DpadFocusable(
        onTap: onTap,
        autofocus: autofocus,
        borderRadius: AppTheme.radiusMd,
        child: ClipRRect(
          borderRadius: AppTheme.radiusMd,
          child: Stack(
            fit: StackFit.expand,
            children: [
              const ColoredBox(color: AppTheme.surface),
              if (imageUrl == null)
                name
              else
                CachedNetworkImage(
                  imageUrl: imageUrl,
                  fit: BoxFit.cover,
                  errorWidget: (_, _, _) => name,
                ),
              if (isLoved) ...[
                DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: AppTheme.radiusMd,
                    border: Border.all(color: AppTheme.accent, width: 3),
                  ),
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.all(5),
                    decoration: const BoxDecoration(
                      color: AppTheme.pictureScrim,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.favorite,
                      size: 18,
                      color: AppTheme.favorites,
                      semanticLabel: AppLocalizations.of(
                        context,
                      )!.cardInFavorites,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
