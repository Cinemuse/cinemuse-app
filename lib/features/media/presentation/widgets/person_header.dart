import 'package:cached_network_image/cached_network_image.dart';
import 'package:cinemuse_app/core/constants/tmdb_image_helper.dart';
import 'package:cinemuse_app/core/presentation/theme/app_theme.dart';
import 'package:cinemuse_app/core/presentation/theme/breakpoints.dart';
import 'package:cinemuse_app/features/media/application/person_providers.dart';
import 'package:cinemuse_app/features/media/domain/person.dart';
import 'package:cinemuse_app/features/media/domain/person_domain_service.dart';
import 'package:cinemuse_app/features/media/presentation/widgets/external_links.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:cinemuse_app/shared/widgets/app_bottom_sheet.dart';
import 'package:cinemuse_app/shared/widgets/dpad_focusable.dart';
import 'package:cinemuse_app/shared/widgets/focus_link.dart';
import 'package:cinemuse_app/shared/widgets/reading_sheet.dart';
import 'package:cinemuse_app/shared/widgets/scroll_to_top_on_focus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:lucide_icons/lucide_icons.dart';

/// The top of a person's page: photo, name, what they do, dates and place,
/// the first lines of the biography, how much of their work the user has
/// seen, and the links. On a phone only the name and the facts stay beside
/// the photo.
class PersonHeader extends StatelessWidget {
  final PersonDetails details;

  const PersonHeader({super.key, required this.details});

  /// Lines stay readable on a wide screen.
  static const double _maxTextWidth = 820;

  @override
  Widget build(BuildContext context) {
    final isCompact = Breakpoints.isCompact(context);
    final photo = _Photo(
      path: details.profilePath,
      width: isCompact ? 112 : (Breakpoints.isLarge(context) ? 200 : 168),
    );
    final facts = _NameAndFacts(details: details);
    final biography = details.biography;
    final links = ExternalLinks(
      ids: details.externalIds,
      homepage: details.homepage,
      type: 'person',
      tmdbId: details.id,
      isBoxed: false,
      isFirstStop: biography == null,
    );
    final rest = [
      if (biography != null) ...[
        ScrollToTopOnFocus(
          child: FocusLink(
            isRowStart: true,
            isRowEnd: true,
            child: _Biography(name: details.name, text: biography),
          ),
        ),
        const SizedBox(height: 16),
      ],
      _SeenBar(personId: details.id),
      if (biography == null) ScrollToTopOnFocus(child: links) else links,
    ];

    if (isCompact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              photo,
              const SizedBox(width: 16),
              Expanded(child: facts),
            ],
          ),
          const SizedBox(height: 16),
          ...rest,
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        photo,
        const SizedBox(width: 32),
        Expanded(
          child: Align(
            alignment: Alignment.topLeft,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _maxTextWidth),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [facts, const SizedBox(height: 16), ...rest],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Photo extends StatelessWidget {
  final String? path;
  final double width;

  const _Photo({required this.path, required this.width});

  @override
  Widget build(BuildContext context) {
    final url = TmdbImageHelper.posterUrl(context, path);
    return ClipRRect(
      borderRadius: AppTheme.radiusLg,
      child: SizedBox(
        width: width,
        height: width * 3 / 2,
        child: url == null
            ? Image.asset('assets/cast_placeholder.png', fit: BoxFit.cover)
            : CachedNetworkImage(
                imageUrl: url,
                fit: BoxFit.cover,
                memCacheWidth: (width * MediaQuery.devicePixelRatioOf(context))
                    .round(),
                placeholder: (_, _) =>
                    const ColoredBox(color: AppTheme.surface),
                errorWidget: (_, _, _) => Image.asset(
                  'assets/cast_placeholder.png',
                  fit: BoxFit.cover,
                ),
              ),
      ),
    );
  }
}

class _NameAndFacts extends ConsumerWidget {
  final PersonDetails details;

  const _NameAndFacts({required this.details});

  /// The jobs named under the name: the main one, then those with the most
  /// titles.
  static const _shownJobs = 3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final filmography = ref.watch(personFilmographyProvider(details.id));
    final mainJob = filmography.mainJob;
    final jobs = [
      if (!mainJob.isPartial) mainJob,
      ...PersonDomainService.jobsBySize(
        filmography.byJob,
      ).where((job) => job != mainJob),
    ].take(_shownJobs);
    final dates = _dates(context, l10n);
    final place = details.placeOfBirth;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          details.name.isEmpty ? l10n.commonUnknown : details.name,
          style: Breakpoints.isCompact(context)
              ? DesktopTypography.heroTitleCompact
              : DesktopTypography.heroTitle,
        ),
        const SizedBox(height: 8),
        if (jobs.isNotEmpty)
          Text(
            jobs.map((job) => l10n.personJob(job.name)).join(' · '),
            style: DesktopTypography.bodySecondary,
          ),
        if (dates != null) _Fact(icon: LucideIcons.calendar, text: dates),
        if (place != null) _Fact(icon: LucideIcons.mapPin, text: place),
      ],
    );
  }

  String? _dates(BuildContext context, AppLocalizations l10n) {
    final birthday = details.birthday;
    if (birthday == null) return null;
    final format = DateFormat.yMMMd(
      Localizations.localeOf(context).languageCode,
    );
    String written(String date) {
      final parsed = DateTime.tryParse(date);
      return parsed == null ? date : format.format(parsed);
    }

    final age = details.ageOn(DateTime.now());
    final deathday = details.deathday;
    final born = written(birthday);
    if (age == null) {
      return deathday == null ? born : '$born – ${written(deathday)}';
    }
    return deathday == null
        ? l10n.personAlive(born, age)
        : l10n.personDied(born, written(deathday), age);
  }
}

class _Fact extends StatelessWidget {
  final IconData icon;
  final String text;

  const _Fact({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(icon, size: 16, color: AppTheme.textMuted),
          ),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: DesktopTypography.captionMeta)),
        ],
      ),
    );
  }
}

/// The biography's first lines. It is where the arrows start, also when it
/// is short; a cut one opens whole in a sheet.
class _Biography extends StatelessWidget {
  final String name;
  final String text;

  const _Biography({required this.name, required this.text});

  static const _maxLines = 4;

  // Where TMDB took the text from: it stays in the sheet, but would be most
  // of what the first lines say.
  static final _source = RegExp(
    r"^(Da Wikipedia, l'enciclopedia libera|"
    r'From Wikipedia, the free encyclopedia)[.,]?\s*',
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final preview = text
        .replaceFirst(_source, '')
        .replaceAll(RegExp(r'\s*\n\s*'), ' ')
        .trim();
    const style = DesktopTypography.bodyPrimary;
    return LayoutBuilder(
      builder: (context, constraints) {
        // Measured like the Text below draws it, so "Read more" shows
        // whenever the text is cut.
        final painter = TextPainter(
          text: TextSpan(text: preview, style: style),
          maxLines: _maxLines,
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout(maxWidth: constraints.maxWidth);
        final isCut = painter.didExceedMaxLines;
        painter.dispose();

        return DpadFocusable(
          autofocus: true,
          // The page goes to its top instead.
          autoScroll: false,
          onTap: isCut
              ? () => AppBottomSheet.show<void>(
                  context: context,
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: ReadingSheet(
                    title: name,
                    meta: l10n.personBiography,
                    text: text,
                  ),
                )
              : null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                preview,
                style: style,
                maxLines: _maxLines,
                overflow: TextOverflow.ellipsis,
              ),
              if (isCut)
                Text(
                  l10n.detailsReadMore,
                  style: DesktopTypography.settingsValue,
                ),
            ],
          ),
        );
      },
    );
  }
}

/// How many titles of the shown job the user has seen.
class _SeenBar extends ConsumerWidget {
  final int personId;

  const _SeenBar({required this.personId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(personSeenStatsProvider(personId));
    if (stats.totalReleased == 0) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context)!;
    final job = ref.watch(personShownJobProvider(personId));

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${l10n.personSeenCount(stats.watchedCount, stats.totalReleased)}'
              ' · ${l10n.personJob(job.name)}',
              style: DesktopTypography.captionMeta,
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: AppTheme.radiusFull,
              child: LinearProgressIndicator(
                value: stats.watchedCount / stats.totalReleased,
                backgroundColor: AppTheme.textWhite.withValues(alpha: 0.1),
                valueColor: const AlwaysStoppedAnimation(AppTheme.accent),
                minHeight: 6,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
