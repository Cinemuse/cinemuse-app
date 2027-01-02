// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get navHome => 'Home';

  @override
  String get navSearch => 'Search';

  @override
  String get navExplore => 'Explore';

  @override
  String get navSettings => 'Settings';

  @override
  String get navLibrary => 'Library';

  @override
  String get commonLoading => 'Loading...';

  @override
  String get commonError => 'Error';

  @override
  String get commonRetry => 'Retry';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonClose => 'Close';

  @override
  String get commonConfirm => 'Confirm';

  @override
  String get commonCreate => 'Create';

  @override
  String get commonDelete => 'Delete';

  @override
  String get commonClearAll => 'Clear All';

  @override
  String get commonUndo => 'Undo';

  @override
  String get commonFeatured => 'FEATURED';

  @override
  String get commonUnexpectedError => 'An unexpected error occurred';

  @override
  String get commonOk => 'OK';

  @override
  String get commonUnknown => 'Unknown';

  @override
  String get commonAnonymous => 'Anonymous';

  @override
  String get commonScrollLeft => 'Scroll left';

  @override
  String get commonScrollRight => 'Scroll right';

  @override
  String get carouselSeeAll => 'See all';

  @override
  String get commonShowPassword => 'Show password';

  @override
  String get commonHidePassword => 'Hide password';

  @override
  String get commonClearSearch => 'Clear search';

  @override
  String get commonShow => 'Show';

  @override
  String get windowMinimize => 'Minimize';

  @override
  String get windowMaximize => 'Maximize';

  @override
  String get windowRestore => 'Restore down';

  @override
  String get liveTvAddToFavorites => 'Add to favorites';

  @override
  String get liveTvRemoveFromFavorites => 'Remove from favorites';

  @override
  String get offlineScreenTitle => 'Connection Required';

  @override
  String get offlineScreenMessage =>
      'This feature requires an internet connection to browse content and stream media.';

  @override
  String get searchPlaceholder => 'Search movies, series, people...';

  @override
  String get searchRecentSearches => 'Recent Searches';

  @override
  String get searchHoldToDelete => 'Hold to delete';

  @override
  String searchNoResults(Object query) {
    return 'No results found for \"$query\"';
  }

  @override
  String get searchEmptyStateTitle => 'Find your next favorite story';

  @override
  String searchItemYear(Object year) {
    return '$year';
  }

  @override
  String get searchMovies => 'Movies';

  @override
  String get searchSeries => 'Series';

  @override
  String get searchPersons => 'People';

  @override
  String get searchHighestRated => 'Highest Rated';

  @override
  String get searchNewestReleases => 'Newest Releases';

  @override
  String get searchNoResultsTitle => 'No results found';

  @override
  String get searchTryAdjusting => 'Try adjusting your filters';

  @override
  String get searchFilteredByPerson => 'Filtered by person';

  @override
  String get searchFilteredByStudio => 'Filtered by studio';

  @override
  String detailsErrorLoadingSeason(Object error) {
    return 'Error loading season: $error';
  }

  @override
  String get detailsSeasonNotFound => 'Season details not found';

  @override
  String detailsListDeleted(Object name) {
    return 'List \'$name\' deleted.';
  }

  @override
  String listTitleRemoved(Object title) {
    return '$title removed';
  }

  @override
  String watchHistoryRemoved(Object title) {
    return '$title: watch history removed';
  }

  @override
  String oneWatchRemoved(Object title) {
    return '$title: one watch removed';
  }

  @override
  String progressCleared(Object title) {
    return '$title: progress cleared';
  }

  @override
  String rewatchCancelled(Object title) {
    return '$title: rewatch cancelled';
  }

  @override
  String get detailsCollectionsTitle => 'Collections';

  @override
  String get detailsCollectionsDesc => 'Your custom themed lists.';

  @override
  String get detailsCollection => 'Collection';

  @override
  String get detailsMoreLikeThis => 'More Like This';

  @override
  String get detailsNewCollection => 'New Collection';

  @override
  String get detailsNoCollections =>
      'No Collections yet. Create one to start organizing!';

  @override
  String get detailsAddToList => 'Add to List';

  @override
  String get detailsNoCustomLists => 'No custom lists yet';

  @override
  String get detailsCreateNewList => 'Create New List';

  @override
  String get detailsMarkPreviousTitle => 'Mark previous?';

  @override
  String detailsMarkPreviousDesc(Object count) {
    return 'Do you also want to mark the $count previous unwatched episode(s) as watched?';
  }

  @override
  String get detailsOnlyThisOne => 'Only this one';

  @override
  String get detailsCollectionNameHint =>
      'Collection Name (e.g., \'Sci-Fi Gems\')';

  @override
  String get homeErrorLoadingFeatures => 'Error loading features';

  @override
  String get homeMoreInfo => 'More Info';

  @override
  String get homeHeroPauseCarousel => 'Pause carousel';

  @override
  String get homeHeroResumeCarousel => 'Resume carousel';

  @override
  String get homeTrendingNow => 'Trending Now';

  @override
  String get homeMoviesInTheaters => 'Movies in Theaters';

  @override
  String get homeNewMoviesOnStreaming => 'New Movies on Streaming';

  @override
  String get homeNewSeries => 'New Series';

  @override
  String get homeTopRatedRecentSeries => 'Top-Rated Recent Series';

  @override
  String homeMoviesLike(String title) {
    return 'Movies Like $title';
  }

  @override
  String homeSeriesLike(String title) {
    return 'Series Like $title';
  }

  @override
  String get homeContinueWatching => 'Continue Watching';

  @override
  String homeTimeLeftMinutes(int minutes) {
    return '$minutes min left';
  }

  @override
  String homeTimeLeftHours(int hours) {
    return '$hours h left';
  }

  @override
  String homeTimeLeftHoursMinutes(int hours, int minutes) {
    return '$hours h $minutes min left';
  }

  @override
  String get homeSportSchedule => 'Sport Schedule';

  @override
  String get sportFootball => 'Football';

  @override
  String get sportBasketball => 'Basketball';

  @override
  String get sportMotorcycling => 'Motorcycling';

  @override
  String get sportVolleyball => 'Volleyball';

  @override
  String get sportAthletics => 'Athletics';

  @override
  String get sportTennis => 'Tennis';

  @override
  String get sportCycling => 'Cycling';

  @override
  String get sportRugby => 'Rugby';

  @override
  String get sportF1 => 'Formula 1';

  @override
  String get sportGeneric => 'Sport Event';

  @override
  String sportWatchOnChannel(String channel) {
    return 'Watch on $channel';
  }

  @override
  String get sportChannelsTitle => 'Channels';

  @override
  String homeRemovedFromContinueWatching(Object title) {
    return 'Removed $title';
  }

  @override
  String get authWelcomeBack => 'Welcome Back';

  @override
  String get authEnterCredentials =>
      'Enter your credentials to access your account';

  @override
  String get authWelcomeBackDesc =>
      'Sign in to access your library and settings';

  @override
  String get authEmail => 'EMAIL';

  @override
  String get authPassword => 'PASSWORD';

  @override
  String get authInvalidEmail => 'Enter a valid email';

  @override
  String get authPasswordTooShort =>
      'The password must be at least 6 characters';

  @override
  String get authSignIn => 'Sign In';

  @override
  String get authCreateAccount => 'Create an account';

  @override
  String get webDownloadApp => 'Download the app';

  @override
  String get webDownloadAppDesc => 'For Android, Windows and Linux.';

  @override
  String settingsErrorSaving(Object error) {
    return 'Error saving: $error';
  }

  @override
  String get detailsEpisodes => 'Episodes';

  @override
  String get detailsCast => 'Cast';

  @override
  String get detailsPlay => 'Play';

  @override
  String get detailsMyList => 'My List';

  @override
  String detailsErrorLoading(Object error) {
    return 'Error loading details: $error';
  }

  @override
  String get detailsDecryptingMetadata => 'Decrypting metadata...';

  @override
  String get detailsEpisodesRegistry => 'Episodes Registry';

  @override
  String detailsEpisodeFallback(int number) {
    return 'Episode $number';
  }

  @override
  String detailsEpisodeWithSeason(int season, int episode, String name) {
    return 'S$season E$episode • $name';
  }

  @override
  String get detailsMarkSeasonWatched => 'Mark season as watched';

  @override
  String get detailsSeasonLabel => 'Season';

  @override
  String detailsSeasonsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Seasons',
      one: '1 Season',
    );
    return '$_temp0';
  }

  @override
  String detailsEpisodesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Episodes',
      one: '1 Episode',
    );
    return '$_temp0';
  }

  @override
  String detailsEpisodeRuntime(int minutes) {
    return '${minutes}m/ep';
  }

  @override
  String detailsPlaySeasonEpisode(int season, int episode) {
    return 'Play S$season E$episode';
  }

  @override
  String detailsSeasonNumber(int num) {
    String _temp0 = intl.Intl.pluralLogic(
      num,
      locale: localeName,
      other: 'Season $num',
      zero: 'Specials',
    );
    return '$_temp0';
  }

  @override
  String get detailsSynopsis => 'Synopsis';

  @override
  String detailsResumeEpisode(int season, int episode) {
    return 'Resume S$season E$episode';
  }

  @override
  String get detailsResume => 'Resume';

  @override
  String get detailsPlayNow => 'Play Now';

  @override
  String get detailsSeriesProgress => 'Series Progress';

  @override
  String get detailsCreativeVision => 'Creative Vision';

  @override
  String get detailsVerdict => 'Verdict';

  @override
  String get detailsVerdictExcellent => 'Sublime';

  @override
  String get detailsVerdictGood => 'Recommended';

  @override
  String get detailsVerdictAverage => 'Watchable';

  @override
  String get detailsVerdictPoor => 'Forgettable';

  @override
  String get detailsReviews => 'Reviews';

  @override
  String get detailsReviewsAll => 'Read all reviews';

  @override
  String get detailsNoReviews => 'No reviews found.';

  @override
  String get detailsFinances => 'Finances';

  @override
  String get detailsProductionDNA => 'Production DNA';

  @override
  String get detailsRate => 'RATE';

  @override
  String get detailsMarkRemaining => 'Mark Remaining';

  @override
  String get detailsMarkAll => 'Mark All';

  @override
  String get detailsRewatchSeries => 'Rewatch Series';

  @override
  String get detailsRemoveAll => 'Clear Watch History';

  @override
  String get detailsSelectDate => 'Select Date';

  @override
  String get detailsMarkEntireSeriesPrompt =>
      'Mark the entire series as watched?';

  @override
  String get detailsManageHistorySeriesPrompt =>
      'Manage your history for this series.';

  @override
  String get detailsClearAllSeriesLogsSubtitle =>
      'Clear all logs for all seasons';

  @override
  String get detailsTrackEpisodeProgress =>
      'Track your progress for this episode.';

  @override
  String get detailsMarkRewatch => 'Mark a Rewatch';

  @override
  String get detailsMarkAsWatched => 'Mark as Watched';

  @override
  String get detailsSeeAllDatesWatched => 'See all dates you watched this';

  @override
  String get detailsRemoveOneWatch => 'Remove One Watch';

  @override
  String get detailsDeleteLatestEntry => 'Delete the latest entry';

  @override
  String get detailsClearAllEpisodeLogs => 'Clear all logs for this episode';

  @override
  String get detailsTrackMovieProgress => 'Track your progress for this movie.';

  @override
  String get detailsClearAllMovieLogs => 'Clear all logs for this movie';

  @override
  String detailsWatchedOnDate(String date) {
    return 'Watched on $date';
  }

  @override
  String get detailsWatchHistoryLogs => 'Watch History Logs';

  @override
  String get detailsErrorLoadingHistory => 'Error loading history';

  @override
  String get detailsBudget => 'Budget';

  @override
  String get detailsRevenue => 'Revenue';

  @override
  String get detailsOfficialWebsite => 'Official Website';

  @override
  String get detailsMedia => 'Media';

  @override
  String get detailsLinks => 'Links';

  @override
  String get detailsLinkOpenFailed => 'Couldn\'t open this link.';

  @override
  String get detailsMore => 'More';

  @override
  String seasonLabel(Object number) {
    return 'Season $number';
  }

  @override
  String detailsEpisodeNumber(Object num) {
    return 'EP $num';
  }

  @override
  String get detailsReadMore => 'Read more';

  @override
  String get detailsShowLess => 'Show less';

  @override
  String get detailsTooltipWatched => 'Watched';

  @override
  String get detailsTooltipMarkWatched =>
      'Mark as Watched (Long press for date)';

  @override
  String get detailsGallery => 'Gallery';

  @override
  String get detailsGallerySubtitle => 'Backdrops, posters, and logos';

  @override
  String detailsBackdropsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Backdrops',
      one: '1 Backdrop',
    );
    return '$_temp0';
  }

  @override
  String detailsPostersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Posters',
      one: '1 Poster',
    );
    return '$_temp0';
  }

  @override
  String detailsLogosCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Logos',
      one: '1 Logo',
    );
    return '$_temp0';
  }

  @override
  String get detailsNoImages => 'No images available';

  @override
  String get detailsBackdrops => 'Backdrops';

  @override
  String get detailsPosters => 'Posters';

  @override
  String get detailsLogos => 'Logos';

  @override
  String get detailsGalleryPrevious => 'Previous Image';

  @override
  String get detailsGalleryNext => 'Next Image';

  @override
  String get detailsGalleryDownload => 'Download Image';

  @override
  String get detailsGalleryDownloadSuccess => 'Image saved successfully';

  @override
  String get personBiography => 'Biography';

  @override
  String get personKnownFor => 'Known For';

  @override
  String get personFilmography => 'Filmography';

  @override
  String personSeenCount(int watched, int total) {
    return 'Seen $watched of $total';
  }

  @override
  String personAlive(String born, int age) {
    return '$born ($age years old)';
  }

  @override
  String personDied(String born, String died, int age) {
    return '$born – $died (aged $age)';
  }

  @override
  String personJob(String job) {
    String _temp0 = intl.Intl.selectLogic(job, {
      'everything': 'Everything',
      'upcoming': 'Upcoming',
      'acting': 'Acting',
      'smallParts': 'Small parts',
      'appearances': 'Documentaries and appearances',
      'directing': 'Directing',
      'writing': 'Writing',
      'creating': 'Series created',
      'production': 'Production',
      'editing': 'Editing',
      'camera': 'Camera',
      'sound': 'Sound and music',
      'art': 'Art direction',
      'visualEffects': 'Visual effects',
      'lighting': 'Lighting',
      'costume': 'Costume and make-up',
      'crew': 'Other work',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String personJobWithCount(String job, int count) {
    return '$job ($count)';
  }

  @override
  String personCredit(String job) {
    String _temp0 = intl.Intl.selectLogic(job, {
      'Director': 'Director',
      'Writer': 'Writer',
      'Screenplay': 'Screenplay',
      'Story': 'Story',
      'Creator': 'Creator',
      'Producer': 'Producer',
      'ExecutiveProducer': 'Executive producer',
      'CoProducer': 'Co-producer',
      'Editor': 'Editor',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String personTitleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titles',
      one: '1 title',
    );
    return '$_temp0';
  }

  @override
  String personShowTitles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Show $count titles',
      one: 'Show 1 title',
    );
    return '$_temp0';
  }

  @override
  String get personJobRow => 'Role';

  @override
  String get personTypeRow => 'Type';

  @override
  String get personSeenRow => 'Seen';

  @override
  String personSeenFilter(String seen) {
    String _temp0 = intl.Intl.selectLogic(seen, {
      'seen': 'Seen',
      'notSeen': 'Not seen',
      'other': 'All',
    });
    return '$_temp0';
  }

  @override
  String personOrder(String order) {
    String _temp0 = intl.Intl.selectLogic(order, {
      'newest': 'Newest',
      'oldest': 'Oldest',
      'popular': 'Most popular',
      'topRated': 'Highest rated',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get playerTracks => 'Audio & subtitles';

  @override
  String get playerQuality => 'Source';

  @override
  String get playerAudio => 'Audio';

  @override
  String get playerSelectQuality => 'Select Source';

  @override
  String get playerSubtitleSize => 'Subtitle Size';

  @override
  String get playerSubtitleDelay => 'Subtitle Delay';

  @override
  String get playerSubtitleDelayReset => 'Reset';

  @override
  String get playerTrackOff => 'Off / Disable';

  @override
  String get playerTrackNoAudio => 'No Audio / Mute';

  @override
  String get playerInternalTracks => 'INTERNAL TRACKS';

  @override
  String get playerAudioTracks => 'AUDIO TRACKS';

  @override
  String get playerExternalTracks => 'EXTERNAL TRACKS';

  @override
  String get playerNoExternalSubtitles => 'No external subtitles found.';

  @override
  String get playerFailedLoadSubtitle => 'Failed to load external subtitle.';

  @override
  String get playerTrackSwitchFailed => 'Couldn\'t switch to this track.';

  @override
  String playerSubtitlesCount(int count) {
    return '$count subtitles';
  }

  @override
  String get playerResolving => 'Resolving stream...';

  @override
  String get playerSkipResolution => 'Skip';

  @override
  String get playerTryingNextSource => 'Stream failed, trying next source...';

  @override
  String playerSoundLanguageMissingTryingNext(String language) {
    return 'This source has no audio in $language: trying the next one';
  }

  @override
  String playerNoSourceWithSoundLanguage(String language) {
    return 'No source with audio in $language found';
  }

  @override
  String playerSourceWithoutSoundLanguage(String language) {
    return 'This source has no audio in $language';
  }

  @override
  String playerProgressNotSaved(String reason) {
    return 'Progress not saved. $reason';
  }

  @override
  String playerEpisodeNotMarkedWatched(String reason) {
    return 'Episode not marked as watched. $reason';
  }

  @override
  String get playerAllSourcesExhausted =>
      'All sources failed. Please go back and try again.';

  @override
  String get playerResolvingYoutube => 'Loading YouTube video...';

  @override
  String playerErrorResolving(Object error) {
    return 'Error resolving stream:\n$error';
  }

  @override
  String get playerYoutubeBlocked =>
      'This trailer can\'t be played in the app.\nYouTube sometimes blocks apps like this one. You can watch it on YouTube instead.';

  @override
  String get playerOpenOnYoutube => 'Open on YouTube';

  @override
  String get playerOpenOnYoutubeFailed =>
      'Couldn\'t open YouTube on this device.';

  @override
  String get playerNoAudioFound => 'No audio tracks found';

  @override
  String get playerNoQualityOptions =>
      'No quality options available for this stream.';

  @override
  String get youtubeDefaultTitle => 'YouTube Video';

  @override
  String get youtubeStreamLabel => 'YouTube Stream';

  @override
  String get playerResolvingStream => 'Resolving Stream...';

  @override
  String get playerCheckingDebridCache => 'Checking debrid cache';

  @override
  String get sectionVisualArchives => 'Visual Archives';

  @override
  String get failureNetwork =>
      'Can\'t reach the server. Check your connection.';

  @override
  String get failureAuth => 'Please sign in again.';

  @override
  String get failureServer => 'The server had a problem. Try again later.';

  @override
  String get failureNotFound => 'This item couldn\'t be found.';

  @override
  String get failureStreaming => 'This video couldn\'t be played.';

  @override
  String get failureValidation => 'Some data was invalid.';

  @override
  String get failureUnknown => 'Something went wrong.';

  @override
  String get debridFileDownloading =>
      'Your debrid service is still downloading this one. Try again later.';

  @override
  String get debridFileCopyright =>
      'Your debrid service refuses this file (copyright).';

  @override
  String get debridFileLimit =>
      'Your debrid service has too many downloads running, or the account reached a limit.';

  @override
  String get debridFileOther =>
      'The source sent an error video instead of the video.';

  @override
  String get shellPressBackAgainToExit => 'Press Back again to exit';

  @override
  String get errorTimeout => 'Connection timed out. Check your connection.';

  @override
  String errorServerStatus(Object statusCode) {
    return 'The server returned an error ($statusCode).';
  }

  @override
  String get errorCertificateHint =>
      'Your system might be missing some root certificates. Try updating Windows or check your firewall/DNS.';

  @override
  String get authErrorInvalidCredentials => 'Invalid email or password.';

  @override
  String get authErrorEmailNotConfirmed => 'Please confirm your email address.';

  @override
  String get authErrorUserExists =>
      'An account with this email already exists.';

  @override
  String get authErrorGeneric => 'Sign in failed. Please try again.';

  @override
  String get updatePreparingInstaller => 'Preparing to launch the installer...';

  @override
  String get updateRestarting => 'Files swapped. Restarting in a moment...';

  @override
  String get genreAction => 'Action';

  @override
  String get genreAdventure => 'Adventure';

  @override
  String get genreAnimation => 'Animation';

  @override
  String get genreComedy => 'Comedy';

  @override
  String get genreCrime => 'Crime';

  @override
  String get genreDocumentary => 'Documentary';

  @override
  String get genreDrama => 'Drama';

  @override
  String get genreFamily => 'Family';

  @override
  String get genreFantasy => 'Fantasy';

  @override
  String get genreHistory => 'History';

  @override
  String get genreHorror => 'Horror';

  @override
  String get genreMusic => 'Music';

  @override
  String get genreMystery => 'Mystery';

  @override
  String get genreRomance => 'Romance';

  @override
  String get genreSciFi => 'Sci-Fi';

  @override
  String get genreTVMovie => 'TV Movie';

  @override
  String get genreThriller => 'Thriller';

  @override
  String get genreWar => 'War';

  @override
  String get genreWestern => 'Western';

  @override
  String get genreActionAdventure => 'Action & Adventure';

  @override
  String get genreKids => 'Kids';

  @override
  String get genreNews => 'News';

  @override
  String get genreReality => 'Reality';

  @override
  String get genreSciFiFantasy => 'Sci-Fi & Fantasy';

  @override
  String get genreSoap => 'Soap';

  @override
  String get genreTalk => 'Talk Show';

  @override
  String get genreWarPolitics => 'War & Politics';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageSpanish => 'Spanish';

  @override
  String get languageFrench => 'French';

  @override
  String get languageGerman => 'German';

  @override
  String get languageItalian => 'Italian';

  @override
  String get languagePortuguese => 'Portuguese';

  @override
  String get languageRussian => 'Russian';

  @override
  String get languageJapanese => 'Japanese';

  @override
  String get languageKorean => 'Korean';

  @override
  String get languageChinese => 'Chinese';

  @override
  String get languageHindi => 'Hindi';

  @override
  String get languageDutch => 'Dutch';

  @override
  String get languageSwedish => 'Swedish';

  @override
  String get languageDanish => 'Danish';

  @override
  String get languagePolish => 'Polish';

  @override
  String get languageTurkish => 'Turkish';

  @override
  String get languageThai => 'Thai';

  @override
  String get languageIndonesian => 'Indonesian';

  @override
  String get languageArabic => 'Arabic';

  @override
  String get languageCzech => 'Czech';

  @override
  String get languageGreek => 'Greek';

  @override
  String get languageFinnish => 'Finnish';

  @override
  String get languageHebrew => 'Hebrew';

  @override
  String get languageHungarian => 'Hungarian';

  @override
  String get languageNorwegian => 'Norwegian';

  @override
  String get languageRomanian => 'Romanian';

  @override
  String get languageUkrainian => 'Ukrainian';

  @override
  String get languageVietnamese => 'Vietnamese';

  @override
  String get languageBulgarian => 'Bulgarian';

  @override
  String get languageCroatian => 'Croatian';

  @override
  String get languageSerbian => 'Serbian';

  @override
  String get languageSlovak => 'Slovak';

  @override
  String get languageSlovenian => 'Slovenian';

  @override
  String get languageEstonian => 'Estonian';

  @override
  String get languageLatvian => 'Latvian';

  @override
  String get languageLithuanian => 'Lithuanian';

  @override
  String get languageIcelandic => 'Icelandic';

  @override
  String get languageCatalan => 'Catalan';

  @override
  String get languageBasque => 'Basque';

  @override
  String get languageGalician => 'Galician';

  @override
  String get languageMalay => 'Malay';

  @override
  String get languagePersian => 'Persian';

  @override
  String get languageTamil => 'Tamil';

  @override
  String get languageTelugu => 'Telugu';

  @override
  String get languageFilipino => 'Filipino';

  @override
  String get languageBengali => 'Bengali';

  @override
  String get streamingErrorNoProviders =>
      'No streaming addons are enabled. Please check your settings.';

  @override
  String get streamingErrorNoResults =>
      'We couldn\'t find a way to play this title right now. Try again later.';

  @override
  String get streamingErrorResolutionFailed =>
      'Failed to resolve the selected stream. Link might not be available in cache.';

  @override
  String get streamingErrorMediaDetails => 'Could not fetch media details.';

  @override
  String get playerFiles => 'Files';

  @override
  String playerFilesCount(int count) {
    return '$count files available';
  }

  @override
  String playerProviderFailed(String time) {
    return 'Failed ($time)';
  }

  @override
  String playerProviderResults(int count, String time) {
    return '$count results ($time)';
  }

  @override
  String get playerSkipToPlayback => 'Skip to playback';

  @override
  String get playerSelectFile => 'Select File';

  @override
  String get playerSubtitles => 'Subtitles';

  @override
  String get commonGoBack => 'Go Back';

  @override
  String get playerNextEpisode => 'Next Episode';

  @override
  String get playerPreviousChannel => 'Previous Channel';

  @override
  String get playerNextChannel => 'Next Channel';

  @override
  String get playerChannelList => 'Channel List';

  @override
  String get playerPlay => 'Play';

  @override
  String get playerPause => 'Pause';

  @override
  String get playerStop => 'Stop';

  @override
  String get playerSkipBackward => 'Rewind 10 seconds';

  @override
  String get playerSkipForward => 'Forward 10 seconds';

  @override
  String get playerMute => 'Mute';

  @override
  String get playerUnmute => 'Unmute';

  @override
  String get playerVolume => 'Volume';

  @override
  String get playerSubtitleAppearance => 'Subtitle Appearance';

  @override
  String get playerLookTab => 'Look';

  @override
  String get playerAppearanceFontSize => 'Font Size';

  @override
  String get playerAppearanceTextColor => 'Text Color';

  @override
  String get playerAppearanceBackground => 'Background Opacity';

  @override
  String get playerAppearanceBottomPadding => 'Bottom Padding';

  @override
  String get playerAppearancePositionBottom => 'Bottom';

  @override
  String get playerAppearancePositionMiddle => 'Middle';

  @override
  String get playerAppearancePositionTop => 'Top';

  @override
  String get playerAppearanceSaveDefault => 'Save as Default';

  @override
  String get playerAppearanceReset => 'Reset to Default';

  @override
  String get playerAppearanceSave => 'Save';

  @override
  String get playerAppearanceSampleText => 'Sample Subtitle Text';

  @override
  String get playerSubtitleSync => 'Subtitle Sync';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsIdentity => 'Identity & Access';

  @override
  String get settingsIdentityDesc =>
      'Manage your personal details and access preferences.';

  @override
  String get settingsCustomization => 'App Customization';

  @override
  String get settingsCustomizationDesc =>
      'Customize your viewing experience and app appearance.';

  @override
  String get settingsIntegrations => 'Addons & Extensions';

  @override
  String get settingsIntegrationsDesc =>
      'Manage streaming providers, addons, and external integrations.';

  @override
  String get settingsInfoUpdates => 'Info & Updates';

  @override
  String get settingsInfoUpdatesDesc => 'The app\'s version and its updates.';

  @override
  String get settingsInfoWeb => 'Info';

  @override
  String get settingsInfoWebDesc =>
      'The version you\'re using, and where to report a problem.';

  @override
  String get settingsInfoWebVersion => 'Version';

  @override
  String get settingsData => 'Data & Storage';

  @override
  String get settingsDataDesc => 'Manage your local data and cache.';

  @override
  String get settingsProvidersTitle => 'Streaming Addons';

  @override
  String get settingsProvidersDesc => 'Manage your Stremio-compatible addons.';

  @override
  String get settingsAddNewAddon => 'ADD NEW ADDON';

  @override
  String get settingsInstall => 'Install';

  @override
  String get settingsAddonHint =>
      'Paste any Stremio manifest URL to add new content sources.';

  @override
  String get settingsInstalledAddons => 'INSTALLED ADDONS';

  @override
  String get settingsNoAddons => 'No addons installed yet';

  @override
  String get settingsAddonSuccess => 'Addon installed successfully';

  @override
  String get settingsAddonInvalid => 'This isn\'t a valid Stremio add-on link.';

  @override
  String get settingsCopiedToClipboard => 'URL copied to clipboard';

  @override
  String get settingsCopy => 'Copy URL';

  @override
  String get settingsRemove => 'Remove';

  @override
  String settingsAddonRemoved(Object name) {
    return '$name removed';
  }

  @override
  String get settingsNativeIntegrations => 'Native Providers';

  @override
  String settingsEnableSource(String name) {
    return 'Enable $name';
  }

  @override
  String get settingsEnableBuiltInAnimeDesc =>
      'Native anime streaming source (No Debrid required)';

  @override
  String settingsAnimeTorrentsNeedDebrid(String name) {
    return '$name needs Real-Debrid or TorBox with an API key';
  }

  @override
  String get settingsDebridServices => 'Debrid Services';

  @override
  String get settingsRealDebridTitle => 'Real-Debrid (Native)';

  @override
  String get settingsRealDebridKey => 'Real-Debrid API Key';

  @override
  String get settingsTorBoxTitle => 'TorBox (Native)';

  @override
  String get settingsTorBoxKey => 'TorBox API Key';

  @override
  String get settingsPreferredDebridTitle => 'Preferred Debrid Provider';

  @override
  String get settingsPreferredDebridDesc =>
      'Service to prioritize when content is cached on multiple providers.';

  @override
  String get settingsOpenSubtitlesTitle => 'OpenSubtitles.com';

  @override
  String get settingsOpenSubtitlesKey => 'OpenSubtitles API Key';

  @override
  String get settingsOpenSubtitlesKeyDesc =>
      'Used for external subtitle lookup. Requires a free API key.';

  @override
  String get settingsOpenSubtitlesAutoDownloadTitle =>
      'Auto-download missing subtitles';

  @override
  String get settingsOpenSubtitlesAutoDownloadDesc =>
      'Automatically fetch subtitles when your preferred language is missing from the stream. Consumes daily API quota.';

  @override
  String get settingsDisplayName => 'Display Name';

  @override
  String get settingsDisplayNameDesc => 'Your public display name.';

  @override
  String get settingsEnterName => 'Enter your name';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsAppLanguage => 'App Language';

  @override
  String get settingsAppLanguageDesc => 'Change the interface language.';

  @override
  String get settingsWatchRegion => 'Streaming Country';

  @override
  String get settingsWatchRegionDesc =>
      'Explore shows the streaming services of this country.';

  @override
  String get settingsUndoTime => 'Undo Time';

  @override
  String get settingsUndoTimeDesc =>
      'How long the Undo message stays after a removal. Off: removals are final at once.';

  @override
  String get settingsUndoTimeOff => 'Off';

  @override
  String settingsUndoTimeSeconds(int seconds) {
    return '$seconds seconds';
  }

  @override
  String get settingsScreenSize => 'Screen Size';

  @override
  String get settingsScreenSizeDesc =>
      'How big text and buttons are on this device. Smaller fits more on screen.';

  @override
  String get settingsStartFullScreen => 'Start in Full Screen';

  @override
  String get settingsStartFullScreenDesc =>
      'Cinemuse opens in full screen on this computer. F11 switches it at any time.';

  @override
  String get settingsNotifications => 'Notifications';

  @override
  String get settingsNotifyReleases => 'New releases';

  @override
  String get settingsNotifyReleasesDesc =>
      'Once a day, what comes out that day in your agenda.';

  @override
  String get settingsNotifyUpdates => 'App updates';

  @override
  String get settingsNotifyUpdatesDesc =>
      'When a new version of Cinemuse is out.';

  @override
  String get settingsNotifyTurningOn =>
      'Turning on… The first time can take half a minute.';

  @override
  String get settingsNotifyBlocked =>
      'Notifications are blocked for Cinemuse. Allow them in this device\'s settings, then try again.';

  @override
  String get notificationOpen => 'Open';

  @override
  String get settingsCloseApp => 'Close Cinemuse';

  @override
  String get settingsCloseAppDesc => 'Closes the app on this computer.';

  @override
  String get reportProblem => 'Report a problem';

  @override
  String get reportProblemDesc => 'Something not working? Tell us from here.';

  @override
  String reportEpisode(String title, int season, int episode) {
    return '$title, season $season, episode $episode';
  }

  @override
  String get reportMessageHint => 'What\'s happening?';

  @override
  String get reportMessageOptionalHint => 'Anything to add? (optional)';

  @override
  String get reportMessageMissing =>
      'Tell us what\'s happening, even in a few words.';

  @override
  String get reportAddScreenshot => 'Add a screenshot';

  @override
  String get reportScreenshotAdded => 'Screenshot added';

  @override
  String get reportRemoveScreenshot => 'Remove the screenshot';

  @override
  String get reportScreenshotRefused =>
      'This picture can\'t be sent. Pick a PNG or JPG of 5 MB at most.';

  @override
  String get reportScreenshotFailed =>
      'The picture couldn\'t be opened. Try another one.';

  @override
  String get reportWhatIsSent =>
      'Your account, the app version, your device and the app\'s recent activity are sent with the report.';

  @override
  String get reportSend => 'Send';

  @override
  String get reportSent => 'Report sent. Thank you!';

  @override
  String get reportNotSent =>
      'The report couldn\'t be sent. Check your connection and try again.';

  @override
  String get settingsAudioLanguage => 'Audio Language';

  @override
  String get settingsAudioLanguageDesc =>
      'Preferred audio language for movies and series.';

  @override
  String get settingsSubtitleLanguage => 'Subtitle Language';

  @override
  String get settingsSubtitleLanguageDesc =>
      'Preferred subtitle language for movies and series.';

  @override
  String get settingsShowSubtitles => 'Show Subtitles';

  @override
  String get settingsShowSubtitlesDesc =>
      'Turn subtitles on when a video starts';

  @override
  String get settingsJapanese => 'Japanese';

  @override
  String get settingsOriginal => 'Original';

  @override
  String get settingsPlayer => 'Media Preferences';

  @override
  String get settingsEnglish => 'English';

  @override
  String get settingsItalian => 'Italian';

  @override
  String get settingsSplitAnimePreferences => 'Split Anime Preferences';

  @override
  String get settingsSplitAnimePreferencesDesc =>
      'Use different audio and subtitle settings for anime.';

  @override
  String get settingsAnimeAudioLanguage => 'Anime Audio Language';

  @override
  String get settingsAnimeAudioLanguageDesc =>
      'Preferred audio language for anime.';

  @override
  String get settingsAnimeShowSubtitles => 'Anime Show Subtitles';

  @override
  String get settingsAnimeShowSubtitlesDesc =>
      'Enable or disable subtitles by default for anime.';

  @override
  String get settingsAnimeSubtitleLanguage => 'Anime Subtitle Language';

  @override
  String get settingsAnimeSubtitleLanguageDesc =>
      'Preferred subtitle language for anime.';

  @override
  String get settingsPrimaryColor => 'Primary Color';

  @override
  String get settingsPrimaryColorDesc => 'Main accent color for the player.';

  @override
  String get settingsSecondaryColor => 'Secondary Color';

  @override
  String get settingsSecondaryColorDesc =>
      'Secondary accent color for the player.';

  @override
  String get settingsOther => 'Other';

  @override
  String get settingsShowDebugPanel => 'Show Debug Panel';

  @override
  String get settingsShowDebugPanelDesc => 'Display technical details overlay.';

  @override
  String get settingsSmartSearch => 'Clean Stream Results';

  @override
  String get settingsSmartSearchDesc =>
      'Automatically hide items like CAM, Screener, 3D, or junk from addon results.';

  @override
  String get settingsMaxResolution => 'Max Resolution';

  @override
  String get settingsMaxResolutionDesc =>
      'Hide streams with a resolution higher than the selected one.';

  @override
  String get settingsTotalDocSize => 'Total Document Size';

  @override
  String get settingsTotalDocSizeDesc => 'Total size of all your stored data.';

  @override
  String get settingsUserProfile => 'User Library';

  @override
  String get settingsWatchedMovies => 'Watched Movies';

  @override
  String get settingsWatchedSeries => 'Watched Series';

  @override
  String get settingsLists => 'Lists';

  @override
  String get settingsAggregatedStats => 'Aggregated Stats';

  @override
  String get settingsSave => 'Save';

  @override
  String get settingsSaved => 'Saved';

  @override
  String get settingsBack => 'Back to Settings';

  @override
  String get settingsLogout => 'Log out';

  @override
  String get settingsProfile => 'Library';

  @override
  String get profileOverview => 'OVERVIEW';

  @override
  String get profileCollections => 'COLLECTIONS';

  @override
  String get profileUserDashboard => 'User Library';

  @override
  String get profileErrorLoading => 'Error loading library';

  @override
  String profileMemberSince(Object year) {
    return 'Member since $year';
  }

  @override
  String get navLiveTV => 'Live TV';

  @override
  String get liveTvTitle => 'Live TV';

  @override
  String get liveTvSelectChannel => 'Select a channel to start watching';

  @override
  String get liveTvNoEpg => 'No program information available';

  @override
  String get liveTvLoading => 'Loading channels...';

  @override
  String get liveTvError => 'Failed to load channels';

  @override
  String get liveTvStreamUnavailable => 'Stream unavailable';

  @override
  String get liveTvStreamUnavailableHint =>
      'This channel may be offline or not available in your country.';

  @override
  String get liveTvAllChannels => 'All';

  @override
  String get liveTvHd => 'HD';

  @override
  String get liveTvNoChannels => 'No channels found';

  @override
  String get liveTvSearchPlaceholder => 'Search channels...';

  @override
  String get settingsLiveTv => 'Live TV';

  @override
  String get settingsLiveTvRewind => 'Rewind length';

  @override
  String get settingsLiveTvRewindDesc =>
      'How far back you can go in a live channel. A device with little free memory keeps less.';

  @override
  String settingsLiveTvRewindMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String get settingsShowSportSchedule => 'Show Sport Schedule on Home';

  @override
  String get settingsShowSportScheduleDesc =>
      'Show upcoming televised sports below Continue Watching.';

  @override
  String get settingsNone => 'None';

  @override
  String get liveTvCategories => 'Categories';

  @override
  String get liveTvProviders => 'Providers';

  @override
  String get liveTvBrowse => 'Browse';

  @override
  String get liveTvGroupMode => 'Grouping';

  @override
  String get agendaTitle => 'Agenda';

  @override
  String get agendaSubtitle => 'Upcoming releases from your library';

  @override
  String get agendaLoading => 'Checking for updates...';

  @override
  String get agendaNoEvents => 'No upcoming releases found';

  @override
  String get agendaToday => 'Today';

  @override
  String get agendaTomorrow => 'Tomorrow';

  @override
  String get agendaThisWeek => 'This Week';

  @override
  String get agendaNextWeek => 'Next Week';

  @override
  String get agendaLater => 'Later';

  @override
  String get agendaMovie => 'Movie';

  @override
  String get agendaSeries => 'Series';

  @override
  String get agendaRecentlyReleased => 'Recently Released';

  @override
  String get agendaTbd => 'TBD / Coming Soon';

  @override
  String get agendaTbdLabel => 'TBD';

  @override
  String updateAvailableMessage(Object version) {
    return 'Version $version is available: Settings → Info & Updates';
  }

  @override
  String get updateInstalledVersion => 'Installed version';

  @override
  String get updateNewVersion => 'New version';

  @override
  String get updateCheck => 'Check for updates';

  @override
  String get updateChecking => 'Checking for updates...';

  @override
  String get updateWhatsNew => 'What\'s new';

  @override
  String get updateNow => 'Update Now';

  @override
  String downloadingUpdate(Object progress) {
    return 'Downloading update $progress%';
  }

  @override
  String get updateFailed => 'Update failed. Please try again later.';

  @override
  String updateNoCompatibleApk(Object abi) {
    return 'No compatible update found for your device architecture ($abi)';
  }

  @override
  String get updateUpToDate => 'App is up to date';

  @override
  String get updateCancel => 'Cancel Update';

  @override
  String get updateNetworkError =>
      'Network error during update. Please check your connection.';

  @override
  String get updateStorageError =>
      'Not enough storage space to download the update.';

  @override
  String get updateSourceError => 'The update source is currently unavailable.';

  @override
  String get updateIntegrityError =>
      'The downloaded update could not be verified, so it was not installed.';

  @override
  String get updateFolderNotWritable =>
      'Cinemuse can\'t update itself in this folder. Move the Cinemuse folder somewhere you own (for example Documents), or download the update from GitHub.';

  @override
  String get updateAlreadyRunning => 'An update is already in progress.';

  @override
  String get updatePermissionDenied =>
      'Cinemuse needs permission to install apps. Allow it in Settings, then try again.';

  @override
  String get updateRequiredTitle => 'Update required';

  @override
  String get updateRequiredMessage =>
      'This version of Cinemuse is too old to work with your account. Update the app to keep using it.';

  @override
  String get menuMoreOptions => 'More Options';

  @override
  String get menuAddToWatchlist => 'Add to Watchlist';

  @override
  String get menuRemoveFromWatchlist => 'Remove from Watchlist';

  @override
  String get watchlistAdded => 'Added to Watchlist';

  @override
  String get watchlistRemoved => 'Removed from Watchlist';

  @override
  String get cardInWatchlist => 'In Watchlist';

  @override
  String get cardInFavorites => 'In Favorites';

  @override
  String get menuAddToFavorites => 'Add to Favorites';

  @override
  String get menuRemoveFromFavorites => 'Remove from Favorites';

  @override
  String get menuRemoveFromList => 'Remove from List';

  @override
  String get menuMarkAsWatched => 'Mark as Watched';

  @override
  String get menuMarkAsUnwatched => 'Mark as Unwatched';

  @override
  String get menuShare => 'Share';

  @override
  String get menuResume => 'Resume';

  @override
  String get menuRestart => 'Restart';

  @override
  String get menuClearProgress => 'Clear Progress';

  @override
  String get menuMarkWatchedNow => 'Mark as watched (now)';

  @override
  String get menuMarkWatchedCustomDate => 'Mark as watched (custom date)';

  @override
  String get menuPlay => 'Play';

  @override
  String get menuStopWatching => 'Stop Watching';

  @override
  String get menuCancelRewatch => 'Cancel Rewatch';

  @override
  String get menuRemoveCachedProvider => 'Remove Cached Stream';

  @override
  String get menuManageWatchHistory => 'Manage Watch History';

  @override
  String get liveTvTabAll => 'All';

  @override
  String get liveTvTabFavorites => 'Favorites';

  @override
  String get liveTvTabRecents => 'Recents';

  @override
  String get liveTvFilterChannels => 'Filter Channels';

  @override
  String get liveTvGroupBy => 'Group by';

  @override
  String get liveTvSubProvider => 'Sub-provider';

  @override
  String get liveTvApplyFilters => 'Apply Filters';

  @override
  String get liveTvClearFilters => 'Clear Filters';

  @override
  String get liveTvAddedToFavorites => 'Added to favorites';

  @override
  String get liveTvRemovedFromFavorites => 'Removed from favorites';

  @override
  String get liveTvNoFavorites => 'No favorite channels yet';

  @override
  String get liveTvNoFavoritesHint =>
      'Long-press a channel to add it to favorites';

  @override
  String get liveTvNoRecents => 'No recently watched channels';

  @override
  String get liveTvPlaylistsDesc =>
      'The Cinemuse channels, plus your own M3U/JSON playlists from links or files.';

  @override
  String get liveTvCinemuseChannels => 'Free-to-air channels';

  @override
  String get liveTvTypeBuiltIn => 'Built-in';

  @override
  String get liveTvAddUrl => 'Add URL';

  @override
  String get liveTvAddFile => 'Add File';

  @override
  String get liveTvAddRemotePlaylist => 'Add Remote Playlist';

  @override
  String get liveTvPlaylistName => 'Playlist Name';

  @override
  String get liveTvPlaylistUrl => 'Playlist URL';

  @override
  String get liveTvPlaylistFormat => 'Format';

  @override
  String get liveTvOpenFileLocation => 'Open File Location';

  @override
  String get liveTvOpenLink => 'Open Link';

  @override
  String get liveTvManagePlaylists => 'Manage Playlists';

  @override
  String get liveTvTypeM3uFile => 'M3U File';

  @override
  String get liveTvTypeJsonFile => 'JSON File';

  @override
  String get liveTvTypeM3uUrl => 'M3U URL';

  @override
  String get liveTvTypeJsonUrl => 'JSON URL';

  @override
  String get liveTvPlaylists => 'Playlists & EPGs';

  @override
  String get liveTvFilterAndPlaylists => 'Filter & Playlists';

  @override
  String get liveTvEpgSection => 'TV Guide (EPG)';

  @override
  String get liveTvCinemuseGuide => 'Guide of the free-to-air channels';

  @override
  String get liveTvAddRemoteGuide => 'Add Remote Guide';

  @override
  String get liveTvGuideName => 'Guide Name';

  @override
  String get liveTvGuideUrl => 'Guide URL';

  @override
  String get liveTvTypeXmltvFile => 'XMLTV File';

  @override
  String get liveTvTypeXmltvUrl => 'XMLTV URL';

  @override
  String get liveTvPlaylistsTitle => 'Playlists';

  @override
  String get liveTvRefreshAll => 'Refresh';

  @override
  String get liveTvRefreshed => 'Playlists and guides refreshed';

  @override
  String liveTvSourceRemoved(Object name) {
    return '$name removed';
  }

  @override
  String liveTvCouldNotLoad(Object details) {
    return 'Couldn\'t load: $details';
  }

  @override
  String liveTvFailedPlaylist(Object name) {
    return '$name (playlist)';
  }

  @override
  String liveTvFailedGuide(Object name) {
    return '$name (EPG)';
  }

  @override
  String liveTvSavedGuideShown(Object details) {
    return 'Showing the saved guide. Couldn\'t update: $details';
  }

  @override
  String liveTvSavedChannelsShown(Object details) {
    return 'Showing the saved channels. Couldn\'t update: $details';
  }

  @override
  String get liveTvNoChannelsInIt => 'No channels found in it.';

  @override
  String get liveTvNoProgrammesInIt => 'No programmes found in it.';

  @override
  String get liveTvFileNotFound => 'The file can\'t be found.';

  @override
  String get tvTimeComments => 'Comments';

  @override
  String get tvTimeNoComments => 'No comments yet.';

  @override
  String get commentsLoadMore => 'Load more comments';

  @override
  String tvTimeReplies(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count replies',
      one: '$count reply',
    );
    return '$_temp0';
  }

  @override
  String get tvTimeLoadingComments => 'Loading comments...';

  @override
  String get tvTimeCommentsError => 'Could not load comments.';

  @override
  String get commentsSpoilerWarning => 'Spoiler Warning';

  @override
  String get commentsTapToReveal => 'Tap to reveal';

  @override
  String get commentsSortMostLiked => 'Most Liked';

  @override
  String get commentsSortRecent => 'Recent';

  @override
  String get commentsSortRating => 'Highest Rating';

  @override
  String get commentsFilterAnyLanguage => 'Any Language';

  @override
  String get commentsFilterEnglish => 'English';

  @override
  String get commentsFilterItalian => 'Italian';

  @override
  String get commentsFilterEnIt => 'English + Italian';

  @override
  String get commentsFilterAllSources => 'All Sources';

  @override
  String get commentsSourceLetterboxd => 'Letterboxd';

  @override
  String get ownReviewAdd => 'Add a review';

  @override
  String get ownReviewEdit => 'Edit review';

  @override
  String get ownReviewNotWatched => 'Mark as watched to review';

  @override
  String get ownReviewEditorTitle => 'Your review';

  @override
  String get ownReviewScoreField => 'Your score';

  @override
  String ownReviewScoreLabel(int score) {
    return 'Score $score out of 10';
  }

  @override
  String get ownReviewTextField => 'Review (optional)';

  @override
  String get ownReviewFormattingHint =>
      '**bold**, *italics*, - lists and > quotes work';

  @override
  String get ownReviewSave => 'Save';

  @override
  String get ownReviewRemove => 'Remove review';

  @override
  String get ownReviewRemoved => 'Review removed';

  @override
  String get ownReviewChangesDiscarded => 'Changes discarded';

  @override
  String get ownReviewLoadError => 'Couldn\'t load your review';

  @override
  String get settingsSearchPreferences => 'Search Preferences';

  @override
  String get settingsAutoSkipProviders => 'Auto-Skip Slow Providers';

  @override
  String get settingsAutoSkipProvidersDesc =>
      'Skip streaming providers that take longer than 10 seconds to respond.';

  @override
  String get profileRecentMovies => 'Recent Movies';

  @override
  String get profileRecentSeries => 'Recent Series';

  @override
  String get statsTimeBreakdown => 'Time Breakdown';

  @override
  String get statsAllTime => 'All Time';

  @override
  String get statsMovies => 'Movies';

  @override
  String get statsSeries => 'Series';

  @override
  String get statsLast7Days => 'Last 7 Days';

  @override
  String get statsLast30Days => 'Last 30 Days';

  @override
  String get statsLastYear => 'Last Year';

  @override
  String get statsMoviesStats => 'Movies Stats';

  @override
  String get statsSeriesStats => 'Series Stats';

  @override
  String get statsEpisodes => 'Episodes';

  @override
  String get statsSeasons => 'Seasons';

  @override
  String get statsTime => 'Time';

  @override
  String get detailsCreatorsAndDirectors => 'Creators & Directors';

  @override
  String get detailsDirector => 'Director';

  @override
  String get detailsCreator => 'Creator';

  @override
  String get detailsWriter => 'Writer';

  @override
  String get detailsWriters => 'Writers';

  @override
  String get detailsPeople => 'Cast & Crew';

  @override
  String get detailsSectionCrew => 'CREW';

  @override
  String get detailsSectionCast => 'CAST';

  @override
  String get detailsTvTimeComments => 'Comments';

  @override
  String get detailsExternalLinks => 'External Links';

  @override
  String get detailsTrack => 'Track';

  @override
  String get detailsWatched => 'Watched';

  @override
  String detailsWatchedCount(int count) {
    return 'Watched x$count';
  }

  @override
  String get detailsUpToDate => 'Up to date';

  @override
  String detailsUpToDateCount(int count) {
    return 'Up to date x$count';
  }

  @override
  String get detailsFinishSeries => 'Finish Series';

  @override
  String get commonNoContent => 'No content available';

  @override
  String get commonStopCasting => 'Stop casting';

  @override
  String get castConnectDevice => 'Connect to device';

  @override
  String get castRefresh => 'Refresh';

  @override
  String get profileNoRecentItems => 'No recently watched items';

  @override
  String get detailsEditList => 'Edit List';

  @override
  String get detailsDeleteList => 'Delete List';

  @override
  String get detailsTvTimeCommentsNotAvailable =>
      'Comments not available for this media';

  @override
  String get detailsTvTimeCommentsNotAvailableSeries =>
      'Comments not available for this series';

  @override
  String get detailsFailedLoadCollection => 'Failed to load collection details';

  @override
  String get detailsFeaturedCritic => 'Featured Critic';

  @override
  String get offlineBannerTitle => 'Offline Mode';

  @override
  String get offlineBannerMessage => 'Showing locally cached content only.';

  @override
  String get castSearching => 'Searching for devices...';

  @override
  String castCastingTo(String deviceName) {
    return 'Casting to $deviceName';
  }

  @override
  String castConnecting(String deviceName) {
    return 'Connecting to $deviceName...';
  }

  @override
  String get castUnsupportedSource =>
      'This source can\'t be cast. Playing on this device instead.';

  @override
  String castConnectionLost(String deviceName) {
    return 'Disconnected from $deviceName';
  }

  @override
  String castSeasonEpisode(int season, int episode) {
    return 'Season $season • Episode $episode';
  }

  @override
  String statsDaysHours(int days, int hours) {
    return '${days}d ${hours}h';
  }

  @override
  String get listWatchLater => 'Watch Later';

  @override
  String get listFavorites => 'Favorites';

  @override
  String get listYourQueue => 'Your queue';

  @override
  String get listCuratedPicks => 'Your curated picks';

  @override
  String get listDropped => 'Dropped';

  @override
  String get listDroppedSubtitle => 'Titles you interrupted.';

  @override
  String get menuRestoreContinueWatching => 'Restore to Continue Watching';

  @override
  String get listUntitled => 'Untitled List';

  @override
  String get listNameHint => 'List Name';

  @override
  String get listDescriptionHint => 'Add a description...';

  @override
  String listItemsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '$count item',
    );
    return '$_temp0';
  }

  @override
  String get listEmptyTitle => 'This list is empty';

  @override
  String get listEmptyMessage => 'Add media from the details page';

  @override
  String get collectionTitleFallback => 'Collection';

  @override
  String get collectionSubtitle => 'Movie Collection';

  @override
  String get menuOpenList => 'Open List';

  @override
  String get listPinToHome => 'Pin to Home';

  @override
  String get listUnpinFromHome => 'Unpin from Home';

  @override
  String get listPinnedSuccess => 'Pinned to Home';

  @override
  String get listUnpinnedSuccess => 'Unpinned from Home';

  @override
  String get playerLiveSources => 'Source';

  @override
  String get playerPictureSize => 'Quality';

  @override
  String get playerPictureSizeSuggestLower =>
      'The stream keeps stopping. Try a lower quality in the Quality menu.';

  @override
  String get playerActiveSource => 'Active';

  @override
  String get playerSourceFailed => 'Unavailable';

  @override
  String get watchHistoryTitle => 'Watch History';

  @override
  String watchHistorySubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count titles',
      one: '1 title',
    );
    return '$_temp0';
  }

  @override
  String watchHistoryFilteredCount(int filtered, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total titles',
      one: '1 title',
    );
    return '$filtered of $_temp0';
  }

  @override
  String watchHistoryBreakdown(int movies, int series) {
    String _temp0 = intl.Intl.pluralLogic(
      movies,
      locale: localeName,
      other: '$movies movies',
      one: '1 movie',
    );
    String _temp1 = intl.Intl.pluralLogic(
      series,
      locale: localeName,
      other: '$series series',
      one: '1 series',
    );
    return '$_temp0, $_temp1';
  }

  @override
  String watchHistoryMoviesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count movies',
      one: '1 movie',
    );
    return '$_temp0';
  }

  @override
  String watchHistoryFilteredMoviesCount(int filtered, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total movies',
      one: '1 movie',
    );
    return '$filtered of $_temp0';
  }

  @override
  String watchHistorySeriesBreakdown(int series, int seasons, int episodes) {
    String _temp0 = intl.Intl.pluralLogic(
      series,
      locale: localeName,
      other: '$series series',
      one: '1 series',
    );
    String _temp1 = intl.Intl.pluralLogic(
      seasons,
      locale: localeName,
      other: '$seasons seasons',
      one: '1 season',
    );
    String _temp2 = intl.Intl.pluralLogic(
      episodes,
      locale: localeName,
      other: '$episodes episodes',
      one: '1 episode',
    );
    return '$_temp0, $_temp1, $_temp2';
  }

  @override
  String watchHistoryFilteredSeriesBreakdown(
    int filteredSeries,
    int totalSeries,
    int seasons,
    int episodes,
  ) {
    String _temp0 = intl.Intl.pluralLogic(
      totalSeries,
      locale: localeName,
      other: '$totalSeries series',
      one: '1 series',
    );
    String _temp1 = intl.Intl.pluralLogic(
      seasons,
      locale: localeName,
      other: '$seasons seasons',
      one: '1 season',
    );
    String _temp2 = intl.Intl.pluralLogic(
      episodes,
      locale: localeName,
      other: '$episodes episodes',
      one: '1 episode',
    );
    return '$filteredSeries of $_temp0, $_temp1, $_temp2';
  }

  @override
  String get watchHistorySearchPlaceholder => 'Search watched titles...';

  @override
  String get watchHistoryAll => 'All';

  @override
  String get watchHistoryStatusAll => 'All Statuses';

  @override
  String get watchHistoryStatusWatching => 'In Progress';

  @override
  String get watchHistoryStatusCompleted => 'Completed';

  @override
  String get watchHistoryStatusDropped => 'Dropped';

  @override
  String get watchHistorySortRecent => 'Recently Watched';

  @override
  String get watchHistorySortTitle => 'Title (A-Z)';

  @override
  String get watchHistoryViewGrid => 'Grid';

  @override
  String get watchHistoryViewTimeline => 'Timeline';

  @override
  String get watchHistoryViewRatings => 'Ratings';

  @override
  String watchHistoryRatedCount(int rated, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total titles',
      one: '1 title',
    );
    return '$rated rated of $_temp0';
  }

  @override
  String get watchHistoryRatingsEmpty => 'Nothing rated yet';

  @override
  String get watchHistoryDateToday => 'Today';

  @override
  String get watchHistoryDateYesterday => 'Yesterday';

  @override
  String get watchHistoryDateThisWeek => 'This Week';

  @override
  String get watchHistoryDateThisMonth => 'This Month';

  @override
  String get watchHistoryReplay => 'Replay';

  @override
  String seasonEpisodeShort(int season, int episode) {
    return 'S$season E$episode';
  }

  @override
  String get watchHistoryEmpty => 'No watch history found';

  @override
  String get watchHistoryGranularityDaily => 'Daily';

  @override
  String get watchHistoryGranularityMonthly => 'Monthly';

  @override
  String get watchHistoryGranularityYearly => 'Yearly';

  @override
  String watchHistoryStackedEpisodes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count episodes',
      one: '1 episode',
    );
    return '$_temp0';
  }

  @override
  String watchHistoryEpisodeRange(int season, int start, int end) {
    return 'S$season E$start–E$end';
  }

  @override
  String watchHistoryMultiSeasonRange(
    int startSeason,
    int startEpisode,
    int endSeason,
    int endEpisode,
  ) {
    return 'S$startSeason E$startEpisode–S$endSeason E$endEpisode';
  }

  @override
  String watchHistorySeasonRange(int startSeason, int endSeason) {
    return 'S$startSeason–S$endSeason';
  }

  @override
  String get watchHistoryFiltersTitle => 'Filters';

  @override
  String get watchHistoryResetFilters => 'Reset';

  @override
  String get watchHistoryApplyFilters => 'Apply Filters';

  @override
  String get watchHistoryFilterType => 'Media Type';

  @override
  String get watchHistoryFilterStatus => 'Watch Status';

  @override
  String get watchHistoryFilterSort => 'Sort By';

  @override
  String get watchHistoryFilterGranularity => 'Timeline Grouping';

  @override
  String watchHistoryActiveFilterCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count filters',
      one: '1 filter',
    );
    return '$_temp0';
  }

  @override
  String get liveTvFullWindow => 'Full Window';

  @override
  String get liveTvSplitView => 'Split View';

  @override
  String get liveTvChannels => 'Channels';

  @override
  String get liveTvCloseOverlay => 'Close channel list';

  @override
  String get liveTvLive => 'Live';

  @override
  String get liveTvGoToLive => 'Go to Live';

  @override
  String get playerFullscreen => 'Fullscreen';

  @override
  String get playerExitFullscreen => 'Exit fullscreen';

  @override
  String get seriesStatusOngoing => 'Ongoing';

  @override
  String get seriesStatusEnded => 'Ended';

  @override
  String get seriesStatusCanceled => 'Canceled';

  @override
  String get seriesStatusInProduction => 'In production';

  @override
  String get seriesStatusPlanned => 'Planned';

  @override
  String get seriesStatusPilot => 'Pilot';

  @override
  String get settingsAnimeTorrentsDesc =>
      'Built-in high-quality anime source (torrent)';

  @override
  String get settingsMovieSiteDesc =>
      'Built-in direct streaming source (no debrid needed)';

  @override
  String get listCardEmpty => 'No titles yet';

  @override
  String get listCardOpenAll => 'Open to see all the titles';

  @override
  String get settingsResolutionAny => 'Any';

  @override
  String get playerTrackForced => 'Forced';

  @override
  String get playerTrackCc => 'CC';

  @override
  String playerTrackNumber(String number) {
    return 'Track $number';
  }

  @override
  String get menuViewWatchHistory => 'View Watch History';

  @override
  String get liveTvJumpToNow => 'Jump to Live';

  @override
  String get liveTvTvGuide => 'TV Guide';

  @override
  String get liveTvNoProgramDetails =>
      'No synopsis available for this program.';

  @override
  String liveTvMinutesRemaining(int minutes) {
    return '${minutes}m remaining';
  }

  @override
  String get playerCached => 'CACHED';

  @override
  String playerErrorPrefix(String error) {
    return 'Error: $error';
  }

  @override
  String exploreMovieGenres(String genre) {
    String _temp0 = intl.Intl.selectLogic(genre, {
      'g28': 'action movies',
      'g12': 'adventure movies',
      'g16': 'animated movies',
      'g35': 'comedies',
      'g80': 'crime movies',
      'g99': 'documentaries',
      'g18': 'dramas',
      'g10751': 'family movies',
      'g14': 'fantasy movies',
      'g36': 'history movies',
      'g27': 'horror movies',
      'g10402': 'music movies',
      'g9648': 'mysteries',
      'g10749': 'romance movies',
      'g878': 'sci-fi movies',
      'g10770': 'TV movies',
      'g53': 'thrillers',
      'g10752': 'war movies',
      'g37': 'westerns',
      'other': 'movies',
    });
    return '$_temp0';
  }

  @override
  String exploreSeriesGenres(String genre) {
    String _temp0 = intl.Intl.selectLogic(genre, {
      'g10759': 'action & adventure series',
      'g16': 'animated series',
      'g35': 'comedy series',
      'g80': 'crime series',
      'g99': 'docuseries',
      'g18': 'drama series',
      'g10751': 'family series',
      'g10762': 'kids\' series',
      'g9648': 'mystery series',
      'g10765': 'sci-fi & fantasy series',
      'g10766': 'soaps',
      'g10768': 'war & politics series',
      'g37': 'western series',
      'other': 'series',
    });
    return '$_temp0';
  }

  @override
  String exploreWhatGender(String what) {
    String _temp0 = intl.Intl.selectLogic(what, {'other': 'other'});
    return '$_temp0';
  }

  @override
  String exploreCountries(String country, String gender) {
    String _temp0 = intl.Intl.selectLogic(country, {
      'IT': 'Italian',
      'US': 'American',
      'GB': 'British',
      'FR': 'French',
      'ES': 'Spanish',
      'KR': 'Korean',
      'JP': 'Japanese',
      'IN': 'Indian',
      'DE': 'German',
      'other': '$country',
    });
    return '$_temp0';
  }

  @override
  String exploreCountryWhatOrder(String country, String what) {
    return '$country $what';
  }

  @override
  String exploreInGenres(int count) {
    return 'in $count genres';
  }

  @override
  String exploreFromCountries(int count) {
    return 'from $count countries';
  }

  @override
  String exploreThemes(String theme, String gender) {
    String _temp0 = intl.Intl.selectLogic(theme, {
      'superheroes': 'about superheroes',
      'heists': 'about heists',
      'timeTravel': 'about time travel',
      'trueStories': 'based on true stories',
      'dystopias': 'set in a dystopia',
      'comingOfAge': 'about growing up',
      'roadTrips': 'about road trips',
      'serialKillers': 'about serial killers',
      'space': 'set in space',
      'zombies': 'about zombies',
      'revenge': 'about revenge',
      'darkComedies': 'with dark humor',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String exploreAboutThemes(int count) {
    return 'about $count themes';
  }

  @override
  String exploreOnServices(String names) {
    return 'on $names';
  }

  @override
  String exploreOnServiceCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'on $count services',
      one: 'on 1 service',
    );
    return '$_temp0';
  }

  @override
  String get exploreOr => 'or';

  @override
  String exploreDecade(String decade) {
    return 'from the ${decade}s';
  }

  @override
  String exploreBeforeYear(String year) {
    return 'from before $year';
  }

  @override
  String exploreFromYear(String year) {
    return 'from $year on';
  }

  @override
  String exploreUpToYear(String year) {
    return 'up to $year';
  }

  @override
  String exploreInYear(String year) {
    return 'from $year';
  }

  @override
  String exploreYearRange(String from, String to) {
    return 'from $from to $to';
  }

  @override
  String exploreCategoryName(String category) {
    String _temp0 = intl.Intl.selectLogic(category, {
      'topRated': 'Top rated',
      'under90': 'Under 90 minutes',
      'longEpics': 'Long epics',
      'newThisYear': 'New this year',
      'classics': 'Classics before 1970',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get exploreAddWord => 'Add a word';

  @override
  String get exploreHeadingLead => 'Explore';

  @override
  String exploreTypeWord(String type) {
    String _temp0 = intl.Intl.selectLogic(type, {
      'movie': 'movies',
      'tv': 'series',
      'person': 'people',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get exploreWallServices => 'Streaming services';

  @override
  String get exploreWallCategories => 'Categories';

  @override
  String get exploreWallGenres => 'Genres';

  @override
  String get exploreWallThemes => 'Themes';

  @override
  String get exploreWallDecades => 'Decades';

  @override
  String get exploreWallCountries => 'Countries';

  @override
  String exploreThemeName(String theme) {
    String _temp0 = intl.Intl.selectLogic(theme, {
      'superheroes': 'Superheroes',
      'heists': 'Heists',
      'timeTravel': 'Time travel',
      'trueStories': 'True stories',
      'dystopias': 'Dystopias',
      'comingOfAge': 'Coming of age',
      'roadTrips': 'Road trips',
      'serialKillers': 'Serial killers',
      'space': 'Set in space',
      'zombies': 'Zombies',
      'revenge': 'Revenge',
      'darkComedies': 'Dark comedies',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String exploreCountryName(String country) {
    String _temp0 = intl.Intl.selectLogic(country, {
      'IT': 'Italy',
      'US': 'USA',
      'GB': 'United Kingdom',
      'FR': 'France',
      'ES': 'Spain',
      'KR': 'South Korea',
      'JP': 'Japan',
      'IN': 'India',
      'DE': 'Germany',
      'other': '$country',
    });
    return '$_temp0';
  }

  @override
  String exploreDecadeName(String decade) {
    String _temp0 = intl.Intl.selectLogic(decade, {
      '1960': '60s',
      '1970': '70s',
      '1980': '80s',
      '1990': '90s',
      'other': '${decade}s',
    });
    return '$_temp0';
  }

  @override
  String exploreBeforeYearName(String year) {
    return 'Before $year';
  }

  @override
  String exploreWordName(String word) {
    String _temp0 = intl.Intl.selectLogic(word, {
      'what': 'What',
      'country': 'Country',
      'theme': 'Theme',
      'service': 'Service',
      'when': 'When',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get exploreAny => 'Any';

  @override
  String get exploreFromYearRow => 'From';

  @override
  String get exploreToYearRow => 'To';

  @override
  String exploreShowMovies(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Show $countString movies',
      one: 'Show 1 movie',
    );
    return '$_temp0';
  }

  @override
  String exploreShowSeries(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Show $countString series',
      one: 'Show 1 series',
    );
    return '$_temp0';
  }

  @override
  String get exploreShow => 'Show';

  @override
  String get exploreNothingFound => 'Nothing found';

  @override
  String get exploreSurpriseMe => 'Surprise me';

  @override
  String get exploreMoreFilters => 'More filters';

  @override
  String get exploreClearMoreFilters => 'Clear';

  @override
  String get exploreOrderRow => 'Order';

  @override
  String exploreOrder(String order) {
    String _temp0 = intl.Intl.selectLogic(order, {
      'popular': 'Most popular',
      'topRated': 'Highest rated',
      'newest': 'Newest',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get exploreMinRatingRow => 'Rating at least';

  @override
  String get exploreLengthRow => 'Length';

  @override
  String exploreLength(String length) {
    String _temp0 = intl.Intl.selectLogic(length, {
      'under90': 'Under 90 min',
      'from90To120': '90 min – 2 h',
      'over120': 'Over 2 h',
      'other': 'Any',
    });
    return '$_temp0';
  }

  @override
  String get exploreMinVotesRow => 'Number of votes';

  @override
  String exploreAtLeast(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString+';
  }

  @override
  String get exploreLanguageRow => 'Original language';

  @override
  String get explorePreviousValue => 'Previous';

  @override
  String get exploreNextValue => 'Next';

  @override
  String get settingsRefreshSources => 'Refresh sources';

  @override
  String get settingsRefreshSourcesDesc =>
      'Fetch the latest source scripts and addresses from the server';

  @override
  String get settingsSourcesRefreshed => 'Sources refreshed';

  @override
  String get introSkip => 'Skip intro';

  @override
  String get introContinue => 'Continue';

  @override
  String get introBack => 'Back';

  @override
  String get introStart => 'Start';

  @override
  String get introWelcomeTitle => 'Welcome to Cinemuse';

  @override
  String get introWelcomeQuestion => 'Which language should the app speak?';

  @override
  String get introWatchTitle => 'How do you like to watch?';

  @override
  String get introAudio => 'Audio';

  @override
  String get introSubtitles => 'Subtitles';

  @override
  String get introSubtitlesOff => 'Off';

  @override
  String get introChangeLater => 'You can change these in Settings.';

  @override
  String get introTitlesTitle => 'Pick a few you love';

  @override
  String get introTitlesDesc =>
      'They go in your Favorites, and Home suggests more like them.';

  @override
  String get introSearchHint => 'Search for a title you love';

  @override
  String get introNotifyTitle => 'Never miss a new episode';

  @override
  String get introNotifyDesc =>
      'Get a message on the day something in your agenda comes out, and when there\'s a new version of Cinemuse.';

  @override
  String get introNotifyTurnOn => 'Turn on notifications';

  @override
  String get introNotifyOn => 'Notifications are on';

  @override
  String get introNotifyNote => 'You can change this in Settings.';

  @override
  String get introBasicsTitle => 'The basics';

  @override
  String get introFindTitle => 'Find a title';

  @override
  String get introFindDesc => 'Search by name, or browse Explore.';

  @override
  String get introWatchedTitle => 'Mark it as watched';

  @override
  String get introWatchedDesc =>
      'Open a title and press the tick. What you play here is saved by itself.';

  @override
  String get introNextTitle => 'See what\'s next';

  @override
  String get introNextDesc =>
      'Home keeps your place. New episodes are in Library, under Agenda.';

  @override
  String get introMoreTitle => 'More options';

  @override
  String introMoreDesc(String how) {
    String _temp0 = intl.Intl.selectLogic(how, {
      'remote': 'Hold OK',
      'touch': 'Press and hold',
      'other': 'Right-click',
    });
    return '$_temp0 on a poster, an episode or a list to open a menu with more options, all over the app.';
  }

  @override
  String get introRemoteHint =>
      'On the remote: Up reaches the menu, Back goes back.';
}
