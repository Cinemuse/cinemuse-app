import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_it.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('it'),
  ];

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navSearch.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get navSearch;

  /// No description provided for @navExplore.
  ///
  /// In en, this message translates to:
  /// **'Explore'**
  String get navExplore;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @navLibrary.
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get navLibrary;

  /// No description provided for @commonLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading...'**
  String get commonLoading;

  /// No description provided for @commonError.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get commonError;

  /// No description provided for @commonRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get commonRetry;

  /// No description provided for @commonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// No description provided for @commonClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get commonClose;

  /// No description provided for @commonConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get commonConfirm;

  /// No description provided for @commonCreate.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get commonCreate;

  /// No description provided for @commonDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get commonDelete;

  /// No description provided for @commonClearAll.
  ///
  /// In en, this message translates to:
  /// **'Clear All'**
  String get commonClearAll;

  /// No description provided for @commonUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get commonUndo;

  /// No description provided for @commonFeatured.
  ///
  /// In en, this message translates to:
  /// **'FEATURED'**
  String get commonFeatured;

  /// No description provided for @commonUnexpectedError.
  ///
  /// In en, this message translates to:
  /// **'An unexpected error occurred'**
  String get commonUnexpectedError;

  /// No description provided for @commonOk.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get commonOk;

  /// No description provided for @commonUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get commonUnknown;

  /// No description provided for @commonAnonymous.
  ///
  /// In en, this message translates to:
  /// **'Anonymous'**
  String get commonAnonymous;

  /// No description provided for @commonScrollLeft.
  ///
  /// In en, this message translates to:
  /// **'Scroll left'**
  String get commonScrollLeft;

  /// No description provided for @commonScrollRight.
  ///
  /// In en, this message translates to:
  /// **'Scroll right'**
  String get commonScrollRight;

  /// No description provided for @carouselSeeAll.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get carouselSeeAll;

  /// No description provided for @commonShowPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get commonShowPassword;

  /// No description provided for @commonHidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get commonHidePassword;

  /// No description provided for @commonClearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get commonClearSearch;

  /// No description provided for @commonShow.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get commonShow;

  /// No description provided for @windowMinimize.
  ///
  /// In en, this message translates to:
  /// **'Minimize'**
  String get windowMinimize;

  /// No description provided for @windowMaximize.
  ///
  /// In en, this message translates to:
  /// **'Maximize'**
  String get windowMaximize;

  /// No description provided for @windowRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore down'**
  String get windowRestore;

  /// No description provided for @liveTvAddToFavorites.
  ///
  /// In en, this message translates to:
  /// **'Add to favorites'**
  String get liveTvAddToFavorites;

  /// No description provided for @liveTvRemoveFromFavorites.
  ///
  /// In en, this message translates to:
  /// **'Remove from favorites'**
  String get liveTvRemoveFromFavorites;

  /// No description provided for @offlineScreenTitle.
  ///
  /// In en, this message translates to:
  /// **'Connection Required'**
  String get offlineScreenTitle;

  /// No description provided for @offlineScreenMessage.
  ///
  /// In en, this message translates to:
  /// **'This feature requires an internet connection to browse content and stream media.'**
  String get offlineScreenMessage;

  /// No description provided for @searchPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Search movies, series, people...'**
  String get searchPlaceholder;

  /// No description provided for @searchRecentSearches.
  ///
  /// In en, this message translates to:
  /// **'Recent Searches'**
  String get searchRecentSearches;

  /// No description provided for @searchHoldToDelete.
  ///
  /// In en, this message translates to:
  /// **'Hold to delete'**
  String get searchHoldToDelete;

  /// No description provided for @searchNoResults.
  ///
  /// In en, this message translates to:
  /// **'No results found for \"{query}\"'**
  String searchNoResults(Object query);

  /// No description provided for @searchEmptyStateTitle.
  ///
  /// In en, this message translates to:
  /// **'Find your next favorite story'**
  String get searchEmptyStateTitle;

  /// No description provided for @searchItemYear.
  ///
  /// In en, this message translates to:
  /// **'{year}'**
  String searchItemYear(Object year);

  /// No description provided for @searchMovies.
  ///
  /// In en, this message translates to:
  /// **'Movies'**
  String get searchMovies;

  /// No description provided for @searchSeries.
  ///
  /// In en, this message translates to:
  /// **'Series'**
  String get searchSeries;

  /// No description provided for @searchPersons.
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get searchPersons;

  /// No description provided for @searchHighestRated.
  ///
  /// In en, this message translates to:
  /// **'Highest Rated'**
  String get searchHighestRated;

  /// No description provided for @searchNewestReleases.
  ///
  /// In en, this message translates to:
  /// **'Newest Releases'**
  String get searchNewestReleases;

  /// No description provided for @searchNoResultsTitle.
  ///
  /// In en, this message translates to:
  /// **'No results found'**
  String get searchNoResultsTitle;

  /// No description provided for @searchTryAdjusting.
  ///
  /// In en, this message translates to:
  /// **'Try adjusting your filters'**
  String get searchTryAdjusting;

  /// No description provided for @searchFilteredByPerson.
  ///
  /// In en, this message translates to:
  /// **'Filtered by person'**
  String get searchFilteredByPerson;

  /// No description provided for @searchFilteredByStudio.
  ///
  /// In en, this message translates to:
  /// **'Filtered by studio'**
  String get searchFilteredByStudio;

  /// No description provided for @detailsErrorLoadingSeason.
  ///
  /// In en, this message translates to:
  /// **'Error loading season: {error}'**
  String detailsErrorLoadingSeason(Object error);

  /// No description provided for @detailsSeasonNotFound.
  ///
  /// In en, this message translates to:
  /// **'Season details not found'**
  String get detailsSeasonNotFound;

  /// No description provided for @detailsListDeleted.
  ///
  /// In en, this message translates to:
  /// **'List \'{name}\' deleted.'**
  String detailsListDeleted(Object name);

  /// No description provided for @listTitleRemoved.
  ///
  /// In en, this message translates to:
  /// **'{title} removed'**
  String listTitleRemoved(Object title);

  /// No description provided for @watchHistoryRemoved.
  ///
  /// In en, this message translates to:
  /// **'{title}: watch history removed'**
  String watchHistoryRemoved(Object title);

  /// No description provided for @oneWatchRemoved.
  ///
  /// In en, this message translates to:
  /// **'{title}: one watch removed'**
  String oneWatchRemoved(Object title);

  /// No description provided for @progressCleared.
  ///
  /// In en, this message translates to:
  /// **'{title}: progress cleared'**
  String progressCleared(Object title);

  /// No description provided for @rewatchCancelled.
  ///
  /// In en, this message translates to:
  /// **'{title}: rewatch cancelled'**
  String rewatchCancelled(Object title);

  /// No description provided for @detailsCollectionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Collections'**
  String get detailsCollectionsTitle;

  /// No description provided for @detailsCollectionsDesc.
  ///
  /// In en, this message translates to:
  /// **'Your custom themed lists.'**
  String get detailsCollectionsDesc;

  /// No description provided for @detailsCollection.
  ///
  /// In en, this message translates to:
  /// **'Collection'**
  String get detailsCollection;

  /// No description provided for @detailsMoreLikeThis.
  ///
  /// In en, this message translates to:
  /// **'More Like This'**
  String get detailsMoreLikeThis;

  /// No description provided for @detailsNewCollection.
  ///
  /// In en, this message translates to:
  /// **'New Collection'**
  String get detailsNewCollection;

  /// No description provided for @detailsNoCollections.
  ///
  /// In en, this message translates to:
  /// **'No Collections yet. Create one to start organizing!'**
  String get detailsNoCollections;

  /// No description provided for @detailsAddToList.
  ///
  /// In en, this message translates to:
  /// **'Add to List'**
  String get detailsAddToList;

  /// No description provided for @detailsNoCustomLists.
  ///
  /// In en, this message translates to:
  /// **'No custom lists yet'**
  String get detailsNoCustomLists;

  /// No description provided for @detailsCreateNewList.
  ///
  /// In en, this message translates to:
  /// **'Create New List'**
  String get detailsCreateNewList;

  /// No description provided for @detailsMarkPreviousTitle.
  ///
  /// In en, this message translates to:
  /// **'Mark previous?'**
  String get detailsMarkPreviousTitle;

  /// No description provided for @detailsMarkPreviousDesc.
  ///
  /// In en, this message translates to:
  /// **'Do you also want to mark the {count} previous unwatched episode(s) as watched?'**
  String detailsMarkPreviousDesc(Object count);

  /// No description provided for @detailsOnlyThisOne.
  ///
  /// In en, this message translates to:
  /// **'Only this one'**
  String get detailsOnlyThisOne;

  /// No description provided for @detailsCollectionNameHint.
  ///
  /// In en, this message translates to:
  /// **'Collection Name (e.g., \'Sci-Fi Gems\')'**
  String get detailsCollectionNameHint;

  /// No description provided for @homeErrorLoadingFeatures.
  ///
  /// In en, this message translates to:
  /// **'Error loading features'**
  String get homeErrorLoadingFeatures;

  /// No description provided for @homeMoreInfo.
  ///
  /// In en, this message translates to:
  /// **'More Info'**
  String get homeMoreInfo;

  /// No description provided for @homeHeroPauseCarousel.
  ///
  /// In en, this message translates to:
  /// **'Pause carousel'**
  String get homeHeroPauseCarousel;

  /// No description provided for @homeHeroResumeCarousel.
  ///
  /// In en, this message translates to:
  /// **'Resume carousel'**
  String get homeHeroResumeCarousel;

  /// No description provided for @homeTrendingNow.
  ///
  /// In en, this message translates to:
  /// **'Trending Now'**
  String get homeTrendingNow;

  /// No description provided for @homeMoviesInTheaters.
  ///
  /// In en, this message translates to:
  /// **'Movies in Theaters'**
  String get homeMoviesInTheaters;

  /// No description provided for @homeNewMoviesOnStreaming.
  ///
  /// In en, this message translates to:
  /// **'New Movies on Streaming'**
  String get homeNewMoviesOnStreaming;

  /// No description provided for @homeNewSeries.
  ///
  /// In en, this message translates to:
  /// **'New Series'**
  String get homeNewSeries;

  /// No description provided for @homeTopRatedRecentSeries.
  ///
  /// In en, this message translates to:
  /// **'Top-Rated Recent Series'**
  String get homeTopRatedRecentSeries;

  /// Home row heading: TMDB's suggestions for a film the user loves
  ///
  /// In en, this message translates to:
  /// **'Movies Like {title}'**
  String homeMoviesLike(String title);

  /// Home row heading: TMDB's suggestions for a series the user loves
  ///
  /// In en, this message translates to:
  /// **'Series Like {title}'**
  String homeSeriesLike(String title);

  /// No description provided for @homeContinueWatching.
  ///
  /// In en, this message translates to:
  /// **'Continue Watching'**
  String get homeContinueWatching;

  /// No description provided for @homeTimeLeftMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min left'**
  String homeTimeLeftMinutes(int minutes);

  /// No description provided for @homeTimeLeftHours.
  ///
  /// In en, this message translates to:
  /// **'{hours} h left'**
  String homeTimeLeftHours(int hours);

  /// No description provided for @homeTimeLeftHoursMinutes.
  ///
  /// In en, this message translates to:
  /// **'{hours} h {minutes} min left'**
  String homeTimeLeftHoursMinutes(int hours, int minutes);

  /// No description provided for @homeSportSchedule.
  ///
  /// In en, this message translates to:
  /// **'Sport Schedule'**
  String get homeSportSchedule;

  /// No description provided for @sportFootball.
  ///
  /// In en, this message translates to:
  /// **'Football'**
  String get sportFootball;

  /// No description provided for @sportBasketball.
  ///
  /// In en, this message translates to:
  /// **'Basketball'**
  String get sportBasketball;

  /// No description provided for @sportMotorcycling.
  ///
  /// In en, this message translates to:
  /// **'Motorcycling'**
  String get sportMotorcycling;

  /// No description provided for @sportVolleyball.
  ///
  /// In en, this message translates to:
  /// **'Volleyball'**
  String get sportVolleyball;

  /// No description provided for @sportAthletics.
  ///
  /// In en, this message translates to:
  /// **'Athletics'**
  String get sportAthletics;

  /// No description provided for @sportTennis.
  ///
  /// In en, this message translates to:
  /// **'Tennis'**
  String get sportTennis;

  /// No description provided for @sportCycling.
  ///
  /// In en, this message translates to:
  /// **'Cycling'**
  String get sportCycling;

  /// No description provided for @sportRugby.
  ///
  /// In en, this message translates to:
  /// **'Rugby'**
  String get sportRugby;

  /// No description provided for @sportF1.
  ///
  /// In en, this message translates to:
  /// **'Formula 1'**
  String get sportF1;

  /// No description provided for @sportGeneric.
  ///
  /// In en, this message translates to:
  /// **'Sport Event'**
  String get sportGeneric;

  /// No description provided for @sportWatchOnChannel.
  ///
  /// In en, this message translates to:
  /// **'Watch on {channel}'**
  String sportWatchOnChannel(String channel);

  /// No description provided for @sportChannelsTitle.
  ///
  /// In en, this message translates to:
  /// **'Channels'**
  String get sportChannelsTitle;

  /// No description provided for @homeRemovedFromContinueWatching.
  ///
  /// In en, this message translates to:
  /// **'Removed {title}'**
  String homeRemovedFromContinueWatching(Object title);

  /// No description provided for @authWelcomeBack.
  ///
  /// In en, this message translates to:
  /// **'Welcome Back'**
  String get authWelcomeBack;

  /// No description provided for @authEnterCredentials.
  ///
  /// In en, this message translates to:
  /// **'Enter your credentials to access your account'**
  String get authEnterCredentials;

  /// No description provided for @authWelcomeBackDesc.
  ///
  /// In en, this message translates to:
  /// **'Sign in to access your library and settings'**
  String get authWelcomeBackDesc;

  /// No description provided for @authEmail.
  ///
  /// In en, this message translates to:
  /// **'EMAIL'**
  String get authEmail;

  /// No description provided for @authPassword.
  ///
  /// In en, this message translates to:
  /// **'PASSWORD'**
  String get authPassword;

  /// No description provided for @authInvalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email'**
  String get authInvalidEmail;

  /// No description provided for @authPasswordTooShort.
  ///
  /// In en, this message translates to:
  /// **'The password must be at least 6 characters'**
  String get authPasswordTooShort;

  /// No description provided for @authSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign In'**
  String get authSignIn;

  /// No description provided for @authCreateAccount.
  ///
  /// In en, this message translates to:
  /// **'Create an account'**
  String get authCreateAccount;

  /// No description provided for @webDownloadApp.
  ///
  /// In en, this message translates to:
  /// **'Download the app'**
  String get webDownloadApp;

  /// No description provided for @webDownloadAppDesc.
  ///
  /// In en, this message translates to:
  /// **'For Android, Windows and Linux.'**
  String get webDownloadAppDesc;

  /// No description provided for @settingsErrorSaving.
  ///
  /// In en, this message translates to:
  /// **'Error saving: {error}'**
  String settingsErrorSaving(Object error);

  /// No description provided for @detailsEpisodes.
  ///
  /// In en, this message translates to:
  /// **'Episodes'**
  String get detailsEpisodes;

  /// No description provided for @detailsCast.
  ///
  /// In en, this message translates to:
  /// **'Cast'**
  String get detailsCast;

  /// No description provided for @detailsPlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get detailsPlay;

  /// No description provided for @detailsMyList.
  ///
  /// In en, this message translates to:
  /// **'My List'**
  String get detailsMyList;

  /// No description provided for @detailsErrorLoading.
  ///
  /// In en, this message translates to:
  /// **'Error loading details: {error}'**
  String detailsErrorLoading(Object error);

  /// No description provided for @detailsDecryptingMetadata.
  ///
  /// In en, this message translates to:
  /// **'Decrypting metadata...'**
  String get detailsDecryptingMetadata;

  /// No description provided for @detailsEpisodesRegistry.
  ///
  /// In en, this message translates to:
  /// **'Episodes Registry'**
  String get detailsEpisodesRegistry;

  /// No description provided for @detailsEpisodeFallback.
  ///
  /// In en, this message translates to:
  /// **'Episode {number}'**
  String detailsEpisodeFallback(int number);

  /// No description provided for @detailsEpisodeWithSeason.
  ///
  /// In en, this message translates to:
  /// **'S{season} E{episode} • {name}'**
  String detailsEpisodeWithSeason(int season, int episode, String name);

  /// No description provided for @detailsMarkSeasonWatched.
  ///
  /// In en, this message translates to:
  /// **'Mark season as watched'**
  String get detailsMarkSeasonWatched;

  /// No description provided for @detailsSeasonLabel.
  ///
  /// In en, this message translates to:
  /// **'Season'**
  String get detailsSeasonLabel;

  /// No description provided for @detailsSeasonsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 Season} other{{count} Seasons}}'**
  String detailsSeasonsCount(int count);

  /// No description provided for @detailsEpisodesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 Episode} other{{count} Episodes}}'**
  String detailsEpisodesCount(int count);

  /// No description provided for @detailsEpisodeRuntime.
  ///
  /// In en, this message translates to:
  /// **'{minutes}m/ep'**
  String detailsEpisodeRuntime(int minutes);

  /// No description provided for @detailsPlaySeasonEpisode.
  ///
  /// In en, this message translates to:
  /// **'Play S{season} E{episode}'**
  String detailsPlaySeasonEpisode(int season, int episode);

  /// No description provided for @detailsSeasonNumber.
  ///
  /// In en, this message translates to:
  /// **'{num, plural, =0{Specials} other{Season {num}}}'**
  String detailsSeasonNumber(int num);

  /// No description provided for @detailsSynopsis.
  ///
  /// In en, this message translates to:
  /// **'Synopsis'**
  String get detailsSynopsis;

  /// No description provided for @detailsResumeEpisode.
  ///
  /// In en, this message translates to:
  /// **'Resume S{season} E{episode}'**
  String detailsResumeEpisode(int season, int episode);

  /// No description provided for @detailsResume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get detailsResume;

  /// No description provided for @detailsPlayNow.
  ///
  /// In en, this message translates to:
  /// **'Play Now'**
  String get detailsPlayNow;

  /// No description provided for @detailsSeriesProgress.
  ///
  /// In en, this message translates to:
  /// **'Series Progress'**
  String get detailsSeriesProgress;

  /// No description provided for @detailsCreativeVision.
  ///
  /// In en, this message translates to:
  /// **'Creative Vision'**
  String get detailsCreativeVision;

  /// No description provided for @detailsVerdict.
  ///
  /// In en, this message translates to:
  /// **'Verdict'**
  String get detailsVerdict;

  /// No description provided for @detailsVerdictExcellent.
  ///
  /// In en, this message translates to:
  /// **'Sublime'**
  String get detailsVerdictExcellent;

  /// No description provided for @detailsVerdictGood.
  ///
  /// In en, this message translates to:
  /// **'Recommended'**
  String get detailsVerdictGood;

  /// No description provided for @detailsVerdictAverage.
  ///
  /// In en, this message translates to:
  /// **'Watchable'**
  String get detailsVerdictAverage;

  /// No description provided for @detailsVerdictPoor.
  ///
  /// In en, this message translates to:
  /// **'Forgettable'**
  String get detailsVerdictPoor;

  /// No description provided for @detailsReviews.
  ///
  /// In en, this message translates to:
  /// **'Reviews'**
  String get detailsReviews;

  /// No description provided for @detailsReviewsAll.
  ///
  /// In en, this message translates to:
  /// **'Read all reviews'**
  String get detailsReviewsAll;

  /// No description provided for @detailsNoReviews.
  ///
  /// In en, this message translates to:
  /// **'No reviews found.'**
  String get detailsNoReviews;

  /// No description provided for @detailsFinances.
  ///
  /// In en, this message translates to:
  /// **'Finances'**
  String get detailsFinances;

  /// No description provided for @detailsProductionDNA.
  ///
  /// In en, this message translates to:
  /// **'Production DNA'**
  String get detailsProductionDNA;

  /// No description provided for @detailsRate.
  ///
  /// In en, this message translates to:
  /// **'RATE'**
  String get detailsRate;

  /// No description provided for @detailsMarkRemaining.
  ///
  /// In en, this message translates to:
  /// **'Mark Remaining'**
  String get detailsMarkRemaining;

  /// No description provided for @detailsMarkAll.
  ///
  /// In en, this message translates to:
  /// **'Mark All'**
  String get detailsMarkAll;

  /// No description provided for @detailsRewatchSeries.
  ///
  /// In en, this message translates to:
  /// **'Rewatch Series'**
  String get detailsRewatchSeries;

  /// No description provided for @detailsRemoveAll.
  ///
  /// In en, this message translates to:
  /// **'Clear Watch History'**
  String get detailsRemoveAll;

  /// No description provided for @detailsSelectDate.
  ///
  /// In en, this message translates to:
  /// **'Select Date'**
  String get detailsSelectDate;

  /// No description provided for @detailsMarkEntireSeriesPrompt.
  ///
  /// In en, this message translates to:
  /// **'Mark the entire series as watched?'**
  String get detailsMarkEntireSeriesPrompt;

  /// No description provided for @detailsManageHistorySeriesPrompt.
  ///
  /// In en, this message translates to:
  /// **'Manage your history for this series.'**
  String get detailsManageHistorySeriesPrompt;

  /// No description provided for @detailsClearAllSeriesLogsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Clear all logs for all seasons'**
  String get detailsClearAllSeriesLogsSubtitle;

  /// No description provided for @detailsTrackEpisodeProgress.
  ///
  /// In en, this message translates to:
  /// **'Track your progress for this episode.'**
  String get detailsTrackEpisodeProgress;

  /// No description provided for @detailsMarkRewatch.
  ///
  /// In en, this message translates to:
  /// **'Mark a Rewatch'**
  String get detailsMarkRewatch;

  /// No description provided for @detailsMarkAsWatched.
  ///
  /// In en, this message translates to:
  /// **'Mark as Watched'**
  String get detailsMarkAsWatched;

  /// No description provided for @detailsSeeAllDatesWatched.
  ///
  /// In en, this message translates to:
  /// **'See all dates you watched this'**
  String get detailsSeeAllDatesWatched;

  /// No description provided for @detailsRemoveOneWatch.
  ///
  /// In en, this message translates to:
  /// **'Remove One Watch'**
  String get detailsRemoveOneWatch;

  /// No description provided for @detailsDeleteLatestEntry.
  ///
  /// In en, this message translates to:
  /// **'Delete the latest entry'**
  String get detailsDeleteLatestEntry;

  /// No description provided for @detailsClearAllEpisodeLogs.
  ///
  /// In en, this message translates to:
  /// **'Clear all logs for this episode'**
  String get detailsClearAllEpisodeLogs;

  /// No description provided for @detailsTrackMovieProgress.
  ///
  /// In en, this message translates to:
  /// **'Track your progress for this movie.'**
  String get detailsTrackMovieProgress;

  /// No description provided for @detailsClearAllMovieLogs.
  ///
  /// In en, this message translates to:
  /// **'Clear all logs for this movie'**
  String get detailsClearAllMovieLogs;

  /// No description provided for @detailsWatchedOnDate.
  ///
  /// In en, this message translates to:
  /// **'Watched on {date}'**
  String detailsWatchedOnDate(String date);

  /// No description provided for @detailsWatchHistoryLogs.
  ///
  /// In en, this message translates to:
  /// **'Watch History Logs'**
  String get detailsWatchHistoryLogs;

  /// No description provided for @detailsErrorLoadingHistory.
  ///
  /// In en, this message translates to:
  /// **'Error loading history'**
  String get detailsErrorLoadingHistory;

  /// No description provided for @detailsBudget.
  ///
  /// In en, this message translates to:
  /// **'Budget'**
  String get detailsBudget;

  /// No description provided for @detailsRevenue.
  ///
  /// In en, this message translates to:
  /// **'Revenue'**
  String get detailsRevenue;

  /// No description provided for @detailsOfficialWebsite.
  ///
  /// In en, this message translates to:
  /// **'Official Website'**
  String get detailsOfficialWebsite;

  /// No description provided for @detailsMedia.
  ///
  /// In en, this message translates to:
  /// **'Media'**
  String get detailsMedia;

  /// No description provided for @detailsLinks.
  ///
  /// In en, this message translates to:
  /// **'Links'**
  String get detailsLinks;

  /// No description provided for @detailsLinkOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open this link.'**
  String get detailsLinkOpenFailed;

  /// No description provided for @detailsMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get detailsMore;

  /// No description provided for @seasonLabel.
  ///
  /// In en, this message translates to:
  /// **'Season {number}'**
  String seasonLabel(Object number);

  /// No description provided for @detailsEpisodeNumber.
  ///
  /// In en, this message translates to:
  /// **'EP {num}'**
  String detailsEpisodeNumber(Object num);

  /// No description provided for @detailsReadMore.
  ///
  /// In en, this message translates to:
  /// **'Read more'**
  String get detailsReadMore;

  /// No description provided for @detailsShowLess.
  ///
  /// In en, this message translates to:
  /// **'Show less'**
  String get detailsShowLess;

  /// No description provided for @detailsTooltipWatched.
  ///
  /// In en, this message translates to:
  /// **'Watched'**
  String get detailsTooltipWatched;

  /// No description provided for @detailsTooltipMarkWatched.
  ///
  /// In en, this message translates to:
  /// **'Mark as Watched (Long press for date)'**
  String get detailsTooltipMarkWatched;

  /// No description provided for @detailsGallery.
  ///
  /// In en, this message translates to:
  /// **'Gallery'**
  String get detailsGallery;

  /// No description provided for @detailsGallerySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Backdrops, posters, and logos'**
  String get detailsGallerySubtitle;

  /// No description provided for @detailsBackdropsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 Backdrop} other{{count} Backdrops}}'**
  String detailsBackdropsCount(int count);

  /// No description provided for @detailsPostersCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 Poster} other{{count} Posters}}'**
  String detailsPostersCount(int count);

  /// No description provided for @detailsLogosCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 Logo} other{{count} Logos}}'**
  String detailsLogosCount(int count);

  /// No description provided for @detailsNoImages.
  ///
  /// In en, this message translates to:
  /// **'No images available'**
  String get detailsNoImages;

  /// No description provided for @detailsBackdrops.
  ///
  /// In en, this message translates to:
  /// **'Backdrops'**
  String get detailsBackdrops;

  /// No description provided for @detailsPosters.
  ///
  /// In en, this message translates to:
  /// **'Posters'**
  String get detailsPosters;

  /// No description provided for @detailsLogos.
  ///
  /// In en, this message translates to:
  /// **'Logos'**
  String get detailsLogos;

  /// No description provided for @detailsGalleryPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous Image'**
  String get detailsGalleryPrevious;

  /// No description provided for @detailsGalleryNext.
  ///
  /// In en, this message translates to:
  /// **'Next Image'**
  String get detailsGalleryNext;

  /// No description provided for @detailsGalleryDownload.
  ///
  /// In en, this message translates to:
  /// **'Download Image'**
  String get detailsGalleryDownload;

  /// No description provided for @detailsGalleryDownloadSuccess.
  ///
  /// In en, this message translates to:
  /// **'Image saved successfully'**
  String get detailsGalleryDownloadSuccess;

  /// No description provided for @personBiography.
  ///
  /// In en, this message translates to:
  /// **'Biography'**
  String get personBiography;

  /// No description provided for @personKnownFor.
  ///
  /// In en, this message translates to:
  /// **'Known For'**
  String get personKnownFor;

  /// No description provided for @personFilmography.
  ///
  /// In en, this message translates to:
  /// **'Filmography'**
  String get personFilmography;

  /// A person's page, over the progress bar; the job (Acting, Directing...) follows it
  ///
  /// In en, this message translates to:
  /// **'Seen {watched} of {total}'**
  String personSeenCount(int watched, int total);

  /// A person's page: the birthday, already written as a date, and the age
  ///
  /// In en, this message translates to:
  /// **'{born} ({age} years old)'**
  String personAlive(String born, int age);

  /// A person's page: the dates of birth and death, already written as dates, and the age
  ///
  /// In en, this message translates to:
  /// **'{born} – {died} (aged {age})'**
  String personDied(String born, String died, int age);

  /// What a person did in a title. upcoming: titles not out yet, with a date or only announced. smallParts: uncredited roles, low places in the cast, one or two episodes. appearances: documentaries they are in or narrate, talk shows, award shows
  ///
  /// In en, this message translates to:
  /// **'{job, select, everything{Everything} upcoming{Upcoming} acting{Acting} smallParts{Small parts} appearances{Documentaries and appearances} directing{Directing} writing{Writing} creating{Series created} production{Production} editing{Editing} camera{Camera} sound{Sound and music} art{Art direction} visualEffects{Visual effects} lighting{Lighting} costume{Costume and make-up} crew{Other work} other{}}'**
  String personJob(String job);

  /// The Filters sheet of a person's page: a job and how many titles it has
  ///
  /// In en, this message translates to:
  /// **'{job} ({count})'**
  String personJobWithCount(String job, int count);

  /// TMDB's most common jobs, without spaces; TMDB sends them only in English, and the others are shown as they come. In Italian the work (Regia), not the person, so it has no gender
  ///
  /// In en, this message translates to:
  /// **'{job, select, Director{Director} Writer{Writer} Screenplay{Screenplay} Story{Story} Creator{Creator} Producer{Producer} ExecutiveProducer{Executive producer} CoProducer{Co-producer} Editor{Editor} other{}}'**
  String personCredit(String job);

  /// No description provided for @personTitleCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 title} other{{count} titles}}'**
  String personTitleCount(int count);

  /// The Filters sheet of a person's page: the closing button
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Show 1 title} other{Show {count} titles}}'**
  String personShowTitles(int count);

  /// No description provided for @personJobRow.
  ///
  /// In en, this message translates to:
  /// **'Role'**
  String get personJobRow;

  /// No description provided for @personTypeRow.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get personTypeRow;

  /// No description provided for @personSeenRow.
  ///
  /// In en, this message translates to:
  /// **'Seen'**
  String get personSeenRow;

  /// The Filters sheet of a person's page, Seen: the value between the arrows; kept short (a phone shows about 14 letters)
  ///
  /// In en, this message translates to:
  /// **'{seen, select, seen{Seen} notSeen{Not seen} other{All}}'**
  String personSeenFilter(String seen);

  /// The Filters sheet of a person's page, Order: the value between the arrows; kept short
  ///
  /// In en, this message translates to:
  /// **'{order, select, newest{Newest} oldest{Oldest} popular{Most popular} topRated{Highest rated} other{}}'**
  String personOrder(String order);

  /// No description provided for @playerTracks.
  ///
  /// In en, this message translates to:
  /// **'Audio & subtitles'**
  String get playerTracks;

  /// No description provided for @playerQuality.
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get playerQuality;

  /// No description provided for @playerAudio.
  ///
  /// In en, this message translates to:
  /// **'Audio'**
  String get playerAudio;

  /// No description provided for @playerSelectQuality.
  ///
  /// In en, this message translates to:
  /// **'Select Source'**
  String get playerSelectQuality;

  /// No description provided for @playerSubtitleSize.
  ///
  /// In en, this message translates to:
  /// **'Subtitle Size'**
  String get playerSubtitleSize;

  /// No description provided for @playerSubtitleDelay.
  ///
  /// In en, this message translates to:
  /// **'Subtitle Delay'**
  String get playerSubtitleDelay;

  /// No description provided for @playerSubtitleDelayReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get playerSubtitleDelayReset;

  /// No description provided for @playerTrackOff.
  ///
  /// In en, this message translates to:
  /// **'Off / Disable'**
  String get playerTrackOff;

  /// No description provided for @playerTrackNoAudio.
  ///
  /// In en, this message translates to:
  /// **'No Audio / Mute'**
  String get playerTrackNoAudio;

  /// No description provided for @playerInternalTracks.
  ///
  /// In en, this message translates to:
  /// **'INTERNAL TRACKS'**
  String get playerInternalTracks;

  /// No description provided for @playerAudioTracks.
  ///
  /// In en, this message translates to:
  /// **'AUDIO TRACKS'**
  String get playerAudioTracks;

  /// No description provided for @playerExternalTracks.
  ///
  /// In en, this message translates to:
  /// **'EXTERNAL TRACKS'**
  String get playerExternalTracks;

  /// No description provided for @playerNoExternalSubtitles.
  ///
  /// In en, this message translates to:
  /// **'No external subtitles found.'**
  String get playerNoExternalSubtitles;

  /// No description provided for @playerFailedLoadSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Failed to load external subtitle.'**
  String get playerFailedLoadSubtitle;

  /// No description provided for @playerTrackSwitchFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t switch to this track.'**
  String get playerTrackSwitchFailed;

  /// No description provided for @playerSubtitlesCount.
  ///
  /// In en, this message translates to:
  /// **'{count} subtitles'**
  String playerSubtitlesCount(int count);

  /// No description provided for @playerResolving.
  ///
  /// In en, this message translates to:
  /// **'Resolving stream...'**
  String get playerResolving;

  /// No description provided for @playerSkipResolution.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get playerSkipResolution;

  /// No description provided for @playerTryingNextSource.
  ///
  /// In en, this message translates to:
  /// **'Stream failed, trying next source...'**
  String get playerTryingNextSource;

  /// No description provided for @playerSoundLanguageMissingTryingNext.
  ///
  /// In en, this message translates to:
  /// **'This source has no audio in {language}: trying the next one'**
  String playerSoundLanguageMissingTryingNext(String language);

  /// No description provided for @playerNoSourceWithSoundLanguage.
  ///
  /// In en, this message translates to:
  /// **'No source with audio in {language} found'**
  String playerNoSourceWithSoundLanguage(String language);

  /// No description provided for @playerSourceWithoutSoundLanguage.
  ///
  /// In en, this message translates to:
  /// **'This source has no audio in {language}'**
  String playerSourceWithoutSoundLanguage(String language);

  /// No description provided for @playerProgressNotSaved.
  ///
  /// In en, this message translates to:
  /// **'Progress not saved. {reason}'**
  String playerProgressNotSaved(String reason);

  /// No description provided for @playerEpisodeNotMarkedWatched.
  ///
  /// In en, this message translates to:
  /// **'Episode not marked as watched. {reason}'**
  String playerEpisodeNotMarkedWatched(String reason);

  /// No description provided for @playerAllSourcesExhausted.
  ///
  /// In en, this message translates to:
  /// **'All sources failed. Please go back and try again.'**
  String get playerAllSourcesExhausted;

  /// No description provided for @playerResolvingYoutube.
  ///
  /// In en, this message translates to:
  /// **'Loading YouTube video...'**
  String get playerResolvingYoutube;

  /// No description provided for @playerErrorResolving.
  ///
  /// In en, this message translates to:
  /// **'Error resolving stream:\n{error}'**
  String playerErrorResolving(Object error);

  /// No description provided for @playerYoutubeBlocked.
  ///
  /// In en, this message translates to:
  /// **'This trailer can\'t be played in the app.\nYouTube sometimes blocks apps like this one. You can watch it on YouTube instead.'**
  String get playerYoutubeBlocked;

  /// No description provided for @playerOpenOnYoutube.
  ///
  /// In en, this message translates to:
  /// **'Open on YouTube'**
  String get playerOpenOnYoutube;

  /// No description provided for @playerOpenOnYoutubeFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open YouTube on this device.'**
  String get playerOpenOnYoutubeFailed;

  /// No description provided for @playerNoAudioFound.
  ///
  /// In en, this message translates to:
  /// **'No audio tracks found'**
  String get playerNoAudioFound;

  /// No description provided for @playerNoQualityOptions.
  ///
  /// In en, this message translates to:
  /// **'No quality options available for this stream.'**
  String get playerNoQualityOptions;

  /// No description provided for @youtubeDefaultTitle.
  ///
  /// In en, this message translates to:
  /// **'YouTube Video'**
  String get youtubeDefaultTitle;

  /// No description provided for @youtubeStreamLabel.
  ///
  /// In en, this message translates to:
  /// **'YouTube Stream'**
  String get youtubeStreamLabel;

  /// No description provided for @playerResolvingStream.
  ///
  /// In en, this message translates to:
  /// **'Resolving Stream...'**
  String get playerResolvingStream;

  /// No description provided for @playerCheckingDebridCache.
  ///
  /// In en, this message translates to:
  /// **'Checking debrid cache'**
  String get playerCheckingDebridCache;

  /// No description provided for @sectionVisualArchives.
  ///
  /// In en, this message translates to:
  /// **'Visual Archives'**
  String get sectionVisualArchives;

  /// No description provided for @failureNetwork.
  ///
  /// In en, this message translates to:
  /// **'Can\'t reach the server. Check your connection.'**
  String get failureNetwork;

  /// No description provided for @failureAuth.
  ///
  /// In en, this message translates to:
  /// **'Please sign in again.'**
  String get failureAuth;

  /// No description provided for @failureServer.
  ///
  /// In en, this message translates to:
  /// **'The server had a problem. Try again later.'**
  String get failureServer;

  /// No description provided for @failureNotFound.
  ///
  /// In en, this message translates to:
  /// **'This item couldn\'t be found.'**
  String get failureNotFound;

  /// No description provided for @failureStreaming.
  ///
  /// In en, this message translates to:
  /// **'This video couldn\'t be played.'**
  String get failureStreaming;

  /// No description provided for @failureValidation.
  ///
  /// In en, this message translates to:
  /// **'Some data was invalid.'**
  String get failureValidation;

  /// No description provided for @failureUnknown.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong.'**
  String get failureUnknown;

  /// No description provided for @debridFileDownloading.
  ///
  /// In en, this message translates to:
  /// **'Your debrid service is still downloading this one. Try again later.'**
  String get debridFileDownloading;

  /// No description provided for @debridFileCopyright.
  ///
  /// In en, this message translates to:
  /// **'Your debrid service refuses this file (copyright).'**
  String get debridFileCopyright;

  /// No description provided for @debridFileLimit.
  ///
  /// In en, this message translates to:
  /// **'Your debrid service has too many downloads running, or the account reached a limit.'**
  String get debridFileLimit;

  /// No description provided for @debridFileOther.
  ///
  /// In en, this message translates to:
  /// **'The source sent an error video instead of the video.'**
  String get debridFileOther;

  /// No description provided for @shellPressBackAgainToExit.
  ///
  /// In en, this message translates to:
  /// **'Press Back again to exit'**
  String get shellPressBackAgainToExit;

  /// No description provided for @errorTimeout.
  ///
  /// In en, this message translates to:
  /// **'Connection timed out. Check your connection.'**
  String get errorTimeout;

  /// No description provided for @errorServerStatus.
  ///
  /// In en, this message translates to:
  /// **'The server returned an error ({statusCode}).'**
  String errorServerStatus(Object statusCode);

  /// No description provided for @errorCertificateHint.
  ///
  /// In en, this message translates to:
  /// **'Your system might be missing some root certificates. Try updating Windows or check your firewall/DNS.'**
  String get errorCertificateHint;

  /// No description provided for @authErrorInvalidCredentials.
  ///
  /// In en, this message translates to:
  /// **'Invalid email or password.'**
  String get authErrorInvalidCredentials;

  /// No description provided for @authErrorEmailNotConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Please confirm your email address.'**
  String get authErrorEmailNotConfirmed;

  /// No description provided for @authErrorUserExists.
  ///
  /// In en, this message translates to:
  /// **'An account with this email already exists.'**
  String get authErrorUserExists;

  /// No description provided for @authErrorGeneric.
  ///
  /// In en, this message translates to:
  /// **'Sign in failed. Please try again.'**
  String get authErrorGeneric;

  /// No description provided for @updatePreparingInstaller.
  ///
  /// In en, this message translates to:
  /// **'Preparing to launch the installer...'**
  String get updatePreparingInstaller;

  /// No description provided for @updateRestarting.
  ///
  /// In en, this message translates to:
  /// **'Files swapped. Restarting in a moment...'**
  String get updateRestarting;

  /// No description provided for @genreAction.
  ///
  /// In en, this message translates to:
  /// **'Action'**
  String get genreAction;

  /// No description provided for @genreAdventure.
  ///
  /// In en, this message translates to:
  /// **'Adventure'**
  String get genreAdventure;

  /// No description provided for @genreAnimation.
  ///
  /// In en, this message translates to:
  /// **'Animation'**
  String get genreAnimation;

  /// No description provided for @genreComedy.
  ///
  /// In en, this message translates to:
  /// **'Comedy'**
  String get genreComedy;

  /// No description provided for @genreCrime.
  ///
  /// In en, this message translates to:
  /// **'Crime'**
  String get genreCrime;

  /// No description provided for @genreDocumentary.
  ///
  /// In en, this message translates to:
  /// **'Documentary'**
  String get genreDocumentary;

  /// No description provided for @genreDrama.
  ///
  /// In en, this message translates to:
  /// **'Drama'**
  String get genreDrama;

  /// No description provided for @genreFamily.
  ///
  /// In en, this message translates to:
  /// **'Family'**
  String get genreFamily;

  /// No description provided for @genreFantasy.
  ///
  /// In en, this message translates to:
  /// **'Fantasy'**
  String get genreFantasy;

  /// No description provided for @genreHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get genreHistory;

  /// No description provided for @genreHorror.
  ///
  /// In en, this message translates to:
  /// **'Horror'**
  String get genreHorror;

  /// No description provided for @genreMusic.
  ///
  /// In en, this message translates to:
  /// **'Music'**
  String get genreMusic;

  /// No description provided for @genreMystery.
  ///
  /// In en, this message translates to:
  /// **'Mystery'**
  String get genreMystery;

  /// No description provided for @genreRomance.
  ///
  /// In en, this message translates to:
  /// **'Romance'**
  String get genreRomance;

  /// No description provided for @genreSciFi.
  ///
  /// In en, this message translates to:
  /// **'Sci-Fi'**
  String get genreSciFi;

  /// No description provided for @genreTVMovie.
  ///
  /// In en, this message translates to:
  /// **'TV Movie'**
  String get genreTVMovie;

  /// No description provided for @genreThriller.
  ///
  /// In en, this message translates to:
  /// **'Thriller'**
  String get genreThriller;

  /// No description provided for @genreWar.
  ///
  /// In en, this message translates to:
  /// **'War'**
  String get genreWar;

  /// No description provided for @genreWestern.
  ///
  /// In en, this message translates to:
  /// **'Western'**
  String get genreWestern;

  /// No description provided for @genreActionAdventure.
  ///
  /// In en, this message translates to:
  /// **'Action & Adventure'**
  String get genreActionAdventure;

  /// No description provided for @genreKids.
  ///
  /// In en, this message translates to:
  /// **'Kids'**
  String get genreKids;

  /// No description provided for @genreNews.
  ///
  /// In en, this message translates to:
  /// **'News'**
  String get genreNews;

  /// No description provided for @genreReality.
  ///
  /// In en, this message translates to:
  /// **'Reality'**
  String get genreReality;

  /// No description provided for @genreSciFiFantasy.
  ///
  /// In en, this message translates to:
  /// **'Sci-Fi & Fantasy'**
  String get genreSciFiFantasy;

  /// No description provided for @genreSoap.
  ///
  /// In en, this message translates to:
  /// **'Soap'**
  String get genreSoap;

  /// No description provided for @genreTalk.
  ///
  /// In en, this message translates to:
  /// **'Talk Show'**
  String get genreTalk;

  /// No description provided for @genreWarPolitics.
  ///
  /// In en, this message translates to:
  /// **'War & Politics'**
  String get genreWarPolitics;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @languageSpanish.
  ///
  /// In en, this message translates to:
  /// **'Spanish'**
  String get languageSpanish;

  /// No description provided for @languageFrench.
  ///
  /// In en, this message translates to:
  /// **'French'**
  String get languageFrench;

  /// No description provided for @languageGerman.
  ///
  /// In en, this message translates to:
  /// **'German'**
  String get languageGerman;

  /// No description provided for @languageItalian.
  ///
  /// In en, this message translates to:
  /// **'Italian'**
  String get languageItalian;

  /// No description provided for @languagePortuguese.
  ///
  /// In en, this message translates to:
  /// **'Portuguese'**
  String get languagePortuguese;

  /// No description provided for @languageRussian.
  ///
  /// In en, this message translates to:
  /// **'Russian'**
  String get languageRussian;

  /// No description provided for @languageJapanese.
  ///
  /// In en, this message translates to:
  /// **'Japanese'**
  String get languageJapanese;

  /// No description provided for @languageKorean.
  ///
  /// In en, this message translates to:
  /// **'Korean'**
  String get languageKorean;

  /// No description provided for @languageChinese.
  ///
  /// In en, this message translates to:
  /// **'Chinese'**
  String get languageChinese;

  /// No description provided for @languageHindi.
  ///
  /// In en, this message translates to:
  /// **'Hindi'**
  String get languageHindi;

  /// No description provided for @languageDutch.
  ///
  /// In en, this message translates to:
  /// **'Dutch'**
  String get languageDutch;

  /// No description provided for @languageSwedish.
  ///
  /// In en, this message translates to:
  /// **'Swedish'**
  String get languageSwedish;

  /// No description provided for @languageDanish.
  ///
  /// In en, this message translates to:
  /// **'Danish'**
  String get languageDanish;

  /// No description provided for @languagePolish.
  ///
  /// In en, this message translates to:
  /// **'Polish'**
  String get languagePolish;

  /// No description provided for @languageTurkish.
  ///
  /// In en, this message translates to:
  /// **'Turkish'**
  String get languageTurkish;

  /// No description provided for @languageThai.
  ///
  /// In en, this message translates to:
  /// **'Thai'**
  String get languageThai;

  /// No description provided for @languageIndonesian.
  ///
  /// In en, this message translates to:
  /// **'Indonesian'**
  String get languageIndonesian;

  /// No description provided for @languageArabic.
  ///
  /// In en, this message translates to:
  /// **'Arabic'**
  String get languageArabic;

  /// No description provided for @languageCzech.
  ///
  /// In en, this message translates to:
  /// **'Czech'**
  String get languageCzech;

  /// No description provided for @languageGreek.
  ///
  /// In en, this message translates to:
  /// **'Greek'**
  String get languageGreek;

  /// No description provided for @languageFinnish.
  ///
  /// In en, this message translates to:
  /// **'Finnish'**
  String get languageFinnish;

  /// No description provided for @languageHebrew.
  ///
  /// In en, this message translates to:
  /// **'Hebrew'**
  String get languageHebrew;

  /// No description provided for @languageHungarian.
  ///
  /// In en, this message translates to:
  /// **'Hungarian'**
  String get languageHungarian;

  /// No description provided for @languageNorwegian.
  ///
  /// In en, this message translates to:
  /// **'Norwegian'**
  String get languageNorwegian;

  /// No description provided for @languageRomanian.
  ///
  /// In en, this message translates to:
  /// **'Romanian'**
  String get languageRomanian;

  /// No description provided for @languageUkrainian.
  ///
  /// In en, this message translates to:
  /// **'Ukrainian'**
  String get languageUkrainian;

  /// No description provided for @languageVietnamese.
  ///
  /// In en, this message translates to:
  /// **'Vietnamese'**
  String get languageVietnamese;

  /// No description provided for @languageBulgarian.
  ///
  /// In en, this message translates to:
  /// **'Bulgarian'**
  String get languageBulgarian;

  /// No description provided for @languageCroatian.
  ///
  /// In en, this message translates to:
  /// **'Croatian'**
  String get languageCroatian;

  /// No description provided for @languageSerbian.
  ///
  /// In en, this message translates to:
  /// **'Serbian'**
  String get languageSerbian;

  /// No description provided for @languageSlovak.
  ///
  /// In en, this message translates to:
  /// **'Slovak'**
  String get languageSlovak;

  /// No description provided for @languageSlovenian.
  ///
  /// In en, this message translates to:
  /// **'Slovenian'**
  String get languageSlovenian;

  /// No description provided for @languageEstonian.
  ///
  /// In en, this message translates to:
  /// **'Estonian'**
  String get languageEstonian;

  /// No description provided for @languageLatvian.
  ///
  /// In en, this message translates to:
  /// **'Latvian'**
  String get languageLatvian;

  /// No description provided for @languageLithuanian.
  ///
  /// In en, this message translates to:
  /// **'Lithuanian'**
  String get languageLithuanian;

  /// No description provided for @languageIcelandic.
  ///
  /// In en, this message translates to:
  /// **'Icelandic'**
  String get languageIcelandic;

  /// No description provided for @languageCatalan.
  ///
  /// In en, this message translates to:
  /// **'Catalan'**
  String get languageCatalan;

  /// No description provided for @languageBasque.
  ///
  /// In en, this message translates to:
  /// **'Basque'**
  String get languageBasque;

  /// No description provided for @languageGalician.
  ///
  /// In en, this message translates to:
  /// **'Galician'**
  String get languageGalician;

  /// No description provided for @languageMalay.
  ///
  /// In en, this message translates to:
  /// **'Malay'**
  String get languageMalay;

  /// No description provided for @languagePersian.
  ///
  /// In en, this message translates to:
  /// **'Persian'**
  String get languagePersian;

  /// No description provided for @languageTamil.
  ///
  /// In en, this message translates to:
  /// **'Tamil'**
  String get languageTamil;

  /// No description provided for @languageTelugu.
  ///
  /// In en, this message translates to:
  /// **'Telugu'**
  String get languageTelugu;

  /// No description provided for @languageFilipino.
  ///
  /// In en, this message translates to:
  /// **'Filipino'**
  String get languageFilipino;

  /// No description provided for @languageBengali.
  ///
  /// In en, this message translates to:
  /// **'Bengali'**
  String get languageBengali;

  /// No description provided for @streamingErrorNoProviders.
  ///
  /// In en, this message translates to:
  /// **'No streaming addons are enabled. Please check your settings.'**
  String get streamingErrorNoProviders;

  /// No description provided for @streamingErrorNoResults.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t find a way to play this title right now. Try again later.'**
  String get streamingErrorNoResults;

  /// No description provided for @streamingErrorResolutionFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to resolve the selected stream. Link might not be available in cache.'**
  String get streamingErrorResolutionFailed;

  /// No description provided for @streamingErrorMediaDetails.
  ///
  /// In en, this message translates to:
  /// **'Could not fetch media details.'**
  String get streamingErrorMediaDetails;

  /// No description provided for @playerFiles.
  ///
  /// In en, this message translates to:
  /// **'Files'**
  String get playerFiles;

  /// No description provided for @playerFilesCount.
  ///
  /// In en, this message translates to:
  /// **'{count} files available'**
  String playerFilesCount(int count);

  /// No description provided for @playerProviderFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed ({time})'**
  String playerProviderFailed(String time);

  /// No description provided for @playerProviderResults.
  ///
  /// In en, this message translates to:
  /// **'{count} results ({time})'**
  String playerProviderResults(int count, String time);

  /// No description provided for @playerSkipToPlayback.
  ///
  /// In en, this message translates to:
  /// **'Skip to playback'**
  String get playerSkipToPlayback;

  /// No description provided for @playerSelectFile.
  ///
  /// In en, this message translates to:
  /// **'Select File'**
  String get playerSelectFile;

  /// No description provided for @playerSubtitles.
  ///
  /// In en, this message translates to:
  /// **'Subtitles'**
  String get playerSubtitles;

  /// No description provided for @commonGoBack.
  ///
  /// In en, this message translates to:
  /// **'Go Back'**
  String get commonGoBack;

  /// No description provided for @playerNextEpisode.
  ///
  /// In en, this message translates to:
  /// **'Next Episode'**
  String get playerNextEpisode;

  /// No description provided for @playerPreviousChannel.
  ///
  /// In en, this message translates to:
  /// **'Previous Channel'**
  String get playerPreviousChannel;

  /// No description provided for @playerNextChannel.
  ///
  /// In en, this message translates to:
  /// **'Next Channel'**
  String get playerNextChannel;

  /// No description provided for @playerChannelList.
  ///
  /// In en, this message translates to:
  /// **'Channel List'**
  String get playerChannelList;

  /// No description provided for @playerPlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get playerPlay;

  /// No description provided for @playerPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get playerPause;

  /// No description provided for @playerStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get playerStop;

  /// No description provided for @playerSkipBackward.
  ///
  /// In en, this message translates to:
  /// **'Rewind 10 seconds'**
  String get playerSkipBackward;

  /// No description provided for @playerSkipForward.
  ///
  /// In en, this message translates to:
  /// **'Forward 10 seconds'**
  String get playerSkipForward;

  /// No description provided for @playerMute.
  ///
  /// In en, this message translates to:
  /// **'Mute'**
  String get playerMute;

  /// No description provided for @playerUnmute.
  ///
  /// In en, this message translates to:
  /// **'Unmute'**
  String get playerUnmute;

  /// No description provided for @playerVolume.
  ///
  /// In en, this message translates to:
  /// **'Volume'**
  String get playerVolume;

  /// No description provided for @playerSubtitleAppearance.
  ///
  /// In en, this message translates to:
  /// **'Subtitle Appearance'**
  String get playerSubtitleAppearance;

  /// No description provided for @playerLookTab.
  ///
  /// In en, this message translates to:
  /// **'Look'**
  String get playerLookTab;

  /// No description provided for @playerAppearanceFontSize.
  ///
  /// In en, this message translates to:
  /// **'Font Size'**
  String get playerAppearanceFontSize;

  /// No description provided for @playerAppearanceTextColor.
  ///
  /// In en, this message translates to:
  /// **'Text Color'**
  String get playerAppearanceTextColor;

  /// No description provided for @playerAppearanceBackground.
  ///
  /// In en, this message translates to:
  /// **'Background Opacity'**
  String get playerAppearanceBackground;

  /// No description provided for @playerAppearanceBottomPadding.
  ///
  /// In en, this message translates to:
  /// **'Bottom Padding'**
  String get playerAppearanceBottomPadding;

  /// No description provided for @playerAppearancePositionBottom.
  ///
  /// In en, this message translates to:
  /// **'Bottom'**
  String get playerAppearancePositionBottom;

  /// No description provided for @playerAppearancePositionMiddle.
  ///
  /// In en, this message translates to:
  /// **'Middle'**
  String get playerAppearancePositionMiddle;

  /// No description provided for @playerAppearancePositionTop.
  ///
  /// In en, this message translates to:
  /// **'Top'**
  String get playerAppearancePositionTop;

  /// No description provided for @playerAppearanceSaveDefault.
  ///
  /// In en, this message translates to:
  /// **'Save as Default'**
  String get playerAppearanceSaveDefault;

  /// No description provided for @playerAppearanceReset.
  ///
  /// In en, this message translates to:
  /// **'Reset to Default'**
  String get playerAppearanceReset;

  /// No description provided for @playerAppearanceSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get playerAppearanceSave;

  /// No description provided for @playerAppearanceSampleText.
  ///
  /// In en, this message translates to:
  /// **'Sample Subtitle Text'**
  String get playerAppearanceSampleText;

  /// No description provided for @playerSubtitleSync.
  ///
  /// In en, this message translates to:
  /// **'Subtitle Sync'**
  String get playerSubtitleSync;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsIdentity.
  ///
  /// In en, this message translates to:
  /// **'Identity & Access'**
  String get settingsIdentity;

  /// No description provided for @settingsIdentityDesc.
  ///
  /// In en, this message translates to:
  /// **'Manage your personal details and access preferences.'**
  String get settingsIdentityDesc;

  /// No description provided for @settingsCustomization.
  ///
  /// In en, this message translates to:
  /// **'App Customization'**
  String get settingsCustomization;

  /// No description provided for @settingsCustomizationDesc.
  ///
  /// In en, this message translates to:
  /// **'Customize your viewing experience and app appearance.'**
  String get settingsCustomizationDesc;

  /// No description provided for @settingsIntegrations.
  ///
  /// In en, this message translates to:
  /// **'Addons & Extensions'**
  String get settingsIntegrations;

  /// No description provided for @settingsIntegrationsDesc.
  ///
  /// In en, this message translates to:
  /// **'Manage streaming providers, addons, and external integrations.'**
  String get settingsIntegrationsDesc;

  /// No description provided for @settingsInfoUpdates.
  ///
  /// In en, this message translates to:
  /// **'Info & Updates'**
  String get settingsInfoUpdates;

  /// No description provided for @settingsInfoUpdatesDesc.
  ///
  /// In en, this message translates to:
  /// **'The app\'s version and its updates.'**
  String get settingsInfoUpdatesDesc;

  /// No description provided for @settingsInfoWeb.
  ///
  /// In en, this message translates to:
  /// **'Info'**
  String get settingsInfoWeb;

  /// No description provided for @settingsInfoWebDesc.
  ///
  /// In en, this message translates to:
  /// **'The version you\'re using, and where to report a problem.'**
  String get settingsInfoWebDesc;

  /// No description provided for @settingsInfoWebVersion.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get settingsInfoWebVersion;

  /// No description provided for @settingsData.
  ///
  /// In en, this message translates to:
  /// **'Data & Storage'**
  String get settingsData;

  /// No description provided for @settingsDataDesc.
  ///
  /// In en, this message translates to:
  /// **'Manage your local data and cache.'**
  String get settingsDataDesc;

  /// No description provided for @settingsProvidersTitle.
  ///
  /// In en, this message translates to:
  /// **'Streaming Addons'**
  String get settingsProvidersTitle;

  /// No description provided for @settingsProvidersDesc.
  ///
  /// In en, this message translates to:
  /// **'Manage your Stremio-compatible addons.'**
  String get settingsProvidersDesc;

  /// No description provided for @settingsAddNewAddon.
  ///
  /// In en, this message translates to:
  /// **'ADD NEW ADDON'**
  String get settingsAddNewAddon;

  /// No description provided for @settingsInstall.
  ///
  /// In en, this message translates to:
  /// **'Install'**
  String get settingsInstall;

  /// No description provided for @settingsAddonHint.
  ///
  /// In en, this message translates to:
  /// **'Paste any Stremio manifest URL to add new content sources.'**
  String get settingsAddonHint;

  /// No description provided for @settingsInstalledAddons.
  ///
  /// In en, this message translates to:
  /// **'INSTALLED ADDONS'**
  String get settingsInstalledAddons;

  /// No description provided for @settingsNoAddons.
  ///
  /// In en, this message translates to:
  /// **'No addons installed yet'**
  String get settingsNoAddons;

  /// No description provided for @settingsAddonSuccess.
  ///
  /// In en, this message translates to:
  /// **'Addon installed successfully'**
  String get settingsAddonSuccess;

  /// No description provided for @settingsAddonInvalid.
  ///
  /// In en, this message translates to:
  /// **'This isn\'t a valid Stremio add-on link.'**
  String get settingsAddonInvalid;

  /// No description provided for @settingsCopiedToClipboard.
  ///
  /// In en, this message translates to:
  /// **'URL copied to clipboard'**
  String get settingsCopiedToClipboard;

  /// No description provided for @settingsCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy URL'**
  String get settingsCopy;

  /// No description provided for @settingsRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get settingsRemove;

  /// No description provided for @settingsAddonRemoved.
  ///
  /// In en, this message translates to:
  /// **'{name} removed'**
  String settingsAddonRemoved(Object name);

  /// No description provided for @settingsNativeIntegrations.
  ///
  /// In en, this message translates to:
  /// **'Native Providers'**
  String get settingsNativeIntegrations;

  /// No description provided for @settingsEnableSource.
  ///
  /// In en, this message translates to:
  /// **'Enable {name}'**
  String settingsEnableSource(String name);

  /// No description provided for @settingsEnableBuiltInAnimeDesc.
  ///
  /// In en, this message translates to:
  /// **'Native anime streaming source (No Debrid required)'**
  String get settingsEnableBuiltInAnimeDesc;

  /// No description provided for @settingsAnimeTorrentsNeedDebrid.
  ///
  /// In en, this message translates to:
  /// **'{name} needs Real-Debrid or TorBox with an API key'**
  String settingsAnimeTorrentsNeedDebrid(String name);

  /// No description provided for @settingsDebridServices.
  ///
  /// In en, this message translates to:
  /// **'Debrid Services'**
  String get settingsDebridServices;

  /// No description provided for @settingsRealDebridTitle.
  ///
  /// In en, this message translates to:
  /// **'Real-Debrid (Native)'**
  String get settingsRealDebridTitle;

  /// No description provided for @settingsRealDebridKey.
  ///
  /// In en, this message translates to:
  /// **'Real-Debrid API Key'**
  String get settingsRealDebridKey;

  /// No description provided for @settingsTorBoxTitle.
  ///
  /// In en, this message translates to:
  /// **'TorBox (Native)'**
  String get settingsTorBoxTitle;

  /// No description provided for @settingsTorBoxKey.
  ///
  /// In en, this message translates to:
  /// **'TorBox API Key'**
  String get settingsTorBoxKey;

  /// No description provided for @settingsPreferredDebridTitle.
  ///
  /// In en, this message translates to:
  /// **'Preferred Debrid Provider'**
  String get settingsPreferredDebridTitle;

  /// No description provided for @settingsPreferredDebridDesc.
  ///
  /// In en, this message translates to:
  /// **'Service to prioritize when content is cached on multiple providers.'**
  String get settingsPreferredDebridDesc;

  /// No description provided for @settingsOpenSubtitlesTitle.
  ///
  /// In en, this message translates to:
  /// **'OpenSubtitles.com'**
  String get settingsOpenSubtitlesTitle;

  /// No description provided for @settingsOpenSubtitlesKey.
  ///
  /// In en, this message translates to:
  /// **'OpenSubtitles API Key'**
  String get settingsOpenSubtitlesKey;

  /// No description provided for @settingsOpenSubtitlesKeyDesc.
  ///
  /// In en, this message translates to:
  /// **'Used for external subtitle lookup. Requires a free API key.'**
  String get settingsOpenSubtitlesKeyDesc;

  /// No description provided for @settingsOpenSubtitlesAutoDownloadTitle.
  ///
  /// In en, this message translates to:
  /// **'Auto-download missing subtitles'**
  String get settingsOpenSubtitlesAutoDownloadTitle;

  /// No description provided for @settingsOpenSubtitlesAutoDownloadDesc.
  ///
  /// In en, this message translates to:
  /// **'Automatically fetch subtitles when your preferred language is missing from the stream. Consumes daily API quota.'**
  String get settingsOpenSubtitlesAutoDownloadDesc;

  /// No description provided for @settingsDisplayName.
  ///
  /// In en, this message translates to:
  /// **'Display Name'**
  String get settingsDisplayName;

  /// No description provided for @settingsDisplayNameDesc.
  ///
  /// In en, this message translates to:
  /// **'Your public display name.'**
  String get settingsDisplayNameDesc;

  /// No description provided for @settingsEnterName.
  ///
  /// In en, this message translates to:
  /// **'Enter your name'**
  String get settingsEnterName;

  /// No description provided for @settingsLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// No description provided for @settingsAppLanguage.
  ///
  /// In en, this message translates to:
  /// **'App Language'**
  String get settingsAppLanguage;

  /// No description provided for @settingsAppLanguageDesc.
  ///
  /// In en, this message translates to:
  /// **'Change the interface language.'**
  String get settingsAppLanguageDesc;

  /// No description provided for @settingsWatchRegion.
  ///
  /// In en, this message translates to:
  /// **'Streaming Country'**
  String get settingsWatchRegion;

  /// No description provided for @settingsWatchRegionDesc.
  ///
  /// In en, this message translates to:
  /// **'Explore shows the streaming services of this country.'**
  String get settingsWatchRegionDesc;

  /// No description provided for @settingsUndoTime.
  ///
  /// In en, this message translates to:
  /// **'Undo Time'**
  String get settingsUndoTime;

  /// No description provided for @settingsUndoTimeDesc.
  ///
  /// In en, this message translates to:
  /// **'How long the Undo message stays after a removal. Off: removals are final at once.'**
  String get settingsUndoTimeDesc;

  /// No description provided for @settingsUndoTimeOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get settingsUndoTimeOff;

  /// No description provided for @settingsUndoTimeSeconds.
  ///
  /// In en, this message translates to:
  /// **'{seconds} seconds'**
  String settingsUndoTimeSeconds(int seconds);

  /// No description provided for @settingsScreenSize.
  ///
  /// In en, this message translates to:
  /// **'Screen Size'**
  String get settingsScreenSize;

  /// No description provided for @settingsScreenSizeDesc.
  ///
  /// In en, this message translates to:
  /// **'How big text and buttons are on this device. Smaller fits more on screen.'**
  String get settingsScreenSizeDesc;

  /// No description provided for @settingsStartFullScreen.
  ///
  /// In en, this message translates to:
  /// **'Start in Full Screen'**
  String get settingsStartFullScreen;

  /// No description provided for @settingsStartFullScreenDesc.
  ///
  /// In en, this message translates to:
  /// **'Cinemuse opens in full screen on this computer. F11 switches it at any time.'**
  String get settingsStartFullScreenDesc;

  /// No description provided for @settingsNotifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get settingsNotifications;

  /// No description provided for @settingsNotifyReleases.
  ///
  /// In en, this message translates to:
  /// **'New releases'**
  String get settingsNotifyReleases;

  /// No description provided for @settingsNotifyReleasesDesc.
  ///
  /// In en, this message translates to:
  /// **'Once a day, what comes out that day in your agenda.'**
  String get settingsNotifyReleasesDesc;

  /// No description provided for @settingsNotifyUpdates.
  ///
  /// In en, this message translates to:
  /// **'App updates'**
  String get settingsNotifyUpdates;

  /// No description provided for @settingsNotifyUpdatesDesc.
  ///
  /// In en, this message translates to:
  /// **'When a new version of Cinemuse is out.'**
  String get settingsNotifyUpdatesDesc;

  /// No description provided for @settingsNotifyTurningOn.
  ///
  /// In en, this message translates to:
  /// **'Turning on… The first time can take half a minute.'**
  String get settingsNotifyTurningOn;

  /// No description provided for @settingsNotifyBlocked.
  ///
  /// In en, this message translates to:
  /// **'Notifications are blocked for Cinemuse. Allow them in this device\'s settings, then try again.'**
  String get settingsNotifyBlocked;

  /// No description provided for @notificationOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get notificationOpen;

  /// No description provided for @settingsCloseApp.
  ///
  /// In en, this message translates to:
  /// **'Close Cinemuse'**
  String get settingsCloseApp;

  /// No description provided for @settingsCloseAppDesc.
  ///
  /// In en, this message translates to:
  /// **'Closes the app on this computer.'**
  String get settingsCloseAppDesc;

  /// No description provided for @reportProblem.
  ///
  /// In en, this message translates to:
  /// **'Report a problem'**
  String get reportProblem;

  /// No description provided for @reportProblemDesc.
  ///
  /// In en, this message translates to:
  /// **'Something not working? Tell us from here.'**
  String get reportProblemDesc;

  /// No description provided for @reportEpisode.
  ///
  /// In en, this message translates to:
  /// **'{title}, season {season}, episode {episode}'**
  String reportEpisode(String title, int season, int episode);

  /// No description provided for @reportMessageHint.
  ///
  /// In en, this message translates to:
  /// **'What\'s happening?'**
  String get reportMessageHint;

  /// No description provided for @reportMessageOptionalHint.
  ///
  /// In en, this message translates to:
  /// **'Anything to add? (optional)'**
  String get reportMessageOptionalHint;

  /// No description provided for @reportMessageMissing.
  ///
  /// In en, this message translates to:
  /// **'Tell us what\'s happening, even in a few words.'**
  String get reportMessageMissing;

  /// No description provided for @reportAddScreenshot.
  ///
  /// In en, this message translates to:
  /// **'Add a screenshot'**
  String get reportAddScreenshot;

  /// No description provided for @reportScreenshotAdded.
  ///
  /// In en, this message translates to:
  /// **'Screenshot added'**
  String get reportScreenshotAdded;

  /// No description provided for @reportRemoveScreenshot.
  ///
  /// In en, this message translates to:
  /// **'Remove the screenshot'**
  String get reportRemoveScreenshot;

  /// No description provided for @reportScreenshotRefused.
  ///
  /// In en, this message translates to:
  /// **'This picture can\'t be sent. Pick a PNG or JPG of 5 MB at most.'**
  String get reportScreenshotRefused;

  /// No description provided for @reportScreenshotFailed.
  ///
  /// In en, this message translates to:
  /// **'The picture couldn\'t be opened. Try another one.'**
  String get reportScreenshotFailed;

  /// No description provided for @reportWhatIsSent.
  ///
  /// In en, this message translates to:
  /// **'Your account, the app version, your device and the app\'s recent activity are sent with the report.'**
  String get reportWhatIsSent;

  /// No description provided for @reportSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get reportSend;

  /// No description provided for @reportSent.
  ///
  /// In en, this message translates to:
  /// **'Report sent. Thank you!'**
  String get reportSent;

  /// No description provided for @reportNotSent.
  ///
  /// In en, this message translates to:
  /// **'The report couldn\'t be sent. Check your connection and try again.'**
  String get reportNotSent;

  /// No description provided for @settingsAudioLanguage.
  ///
  /// In en, this message translates to:
  /// **'Audio Language'**
  String get settingsAudioLanguage;

  /// No description provided for @settingsAudioLanguageDesc.
  ///
  /// In en, this message translates to:
  /// **'Preferred audio language for movies and series.'**
  String get settingsAudioLanguageDesc;

  /// No description provided for @settingsSubtitleLanguage.
  ///
  /// In en, this message translates to:
  /// **'Subtitle Language'**
  String get settingsSubtitleLanguage;

  /// No description provided for @settingsSubtitleLanguageDesc.
  ///
  /// In en, this message translates to:
  /// **'Preferred subtitle language for movies and series.'**
  String get settingsSubtitleLanguageDesc;

  /// No description provided for @settingsShowSubtitles.
  ///
  /// In en, this message translates to:
  /// **'Show Subtitles'**
  String get settingsShowSubtitles;

  /// No description provided for @settingsShowSubtitlesDesc.
  ///
  /// In en, this message translates to:
  /// **'Turn subtitles on when a video starts'**
  String get settingsShowSubtitlesDesc;

  /// No description provided for @settingsJapanese.
  ///
  /// In en, this message translates to:
  /// **'Japanese'**
  String get settingsJapanese;

  /// No description provided for @settingsOriginal.
  ///
  /// In en, this message translates to:
  /// **'Original'**
  String get settingsOriginal;

  /// No description provided for @settingsPlayer.
  ///
  /// In en, this message translates to:
  /// **'Media Preferences'**
  String get settingsPlayer;

  /// No description provided for @settingsEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get settingsEnglish;

  /// No description provided for @settingsItalian.
  ///
  /// In en, this message translates to:
  /// **'Italian'**
  String get settingsItalian;

  /// No description provided for @settingsSplitAnimePreferences.
  ///
  /// In en, this message translates to:
  /// **'Split Anime Preferences'**
  String get settingsSplitAnimePreferences;

  /// No description provided for @settingsSplitAnimePreferencesDesc.
  ///
  /// In en, this message translates to:
  /// **'Use different audio and subtitle settings for anime.'**
  String get settingsSplitAnimePreferencesDesc;

  /// No description provided for @settingsAnimeAudioLanguage.
  ///
  /// In en, this message translates to:
  /// **'Anime Audio Language'**
  String get settingsAnimeAudioLanguage;

  /// No description provided for @settingsAnimeAudioLanguageDesc.
  ///
  /// In en, this message translates to:
  /// **'Preferred audio language for anime.'**
  String get settingsAnimeAudioLanguageDesc;

  /// No description provided for @settingsAnimeShowSubtitles.
  ///
  /// In en, this message translates to:
  /// **'Anime Show Subtitles'**
  String get settingsAnimeShowSubtitles;

  /// No description provided for @settingsAnimeShowSubtitlesDesc.
  ///
  /// In en, this message translates to:
  /// **'Enable or disable subtitles by default for anime.'**
  String get settingsAnimeShowSubtitlesDesc;

  /// No description provided for @settingsAnimeSubtitleLanguage.
  ///
  /// In en, this message translates to:
  /// **'Anime Subtitle Language'**
  String get settingsAnimeSubtitleLanguage;

  /// No description provided for @settingsAnimeSubtitleLanguageDesc.
  ///
  /// In en, this message translates to:
  /// **'Preferred subtitle language for anime.'**
  String get settingsAnimeSubtitleLanguageDesc;

  /// No description provided for @settingsPrimaryColor.
  ///
  /// In en, this message translates to:
  /// **'Primary Color'**
  String get settingsPrimaryColor;

  /// No description provided for @settingsPrimaryColorDesc.
  ///
  /// In en, this message translates to:
  /// **'Main accent color for the player.'**
  String get settingsPrimaryColorDesc;

  /// No description provided for @settingsSecondaryColor.
  ///
  /// In en, this message translates to:
  /// **'Secondary Color'**
  String get settingsSecondaryColor;

  /// No description provided for @settingsSecondaryColorDesc.
  ///
  /// In en, this message translates to:
  /// **'Secondary accent color for the player.'**
  String get settingsSecondaryColorDesc;

  /// No description provided for @settingsOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get settingsOther;

  /// No description provided for @settingsShowDebugPanel.
  ///
  /// In en, this message translates to:
  /// **'Show Debug Panel'**
  String get settingsShowDebugPanel;

  /// No description provided for @settingsShowDebugPanelDesc.
  ///
  /// In en, this message translates to:
  /// **'Display technical details overlay.'**
  String get settingsShowDebugPanelDesc;

  /// No description provided for @settingsSmartSearch.
  ///
  /// In en, this message translates to:
  /// **'Clean Stream Results'**
  String get settingsSmartSearch;

  /// No description provided for @settingsSmartSearchDesc.
  ///
  /// In en, this message translates to:
  /// **'Automatically hide items like CAM, Screener, 3D, or junk from addon results.'**
  String get settingsSmartSearchDesc;

  /// No description provided for @settingsMaxResolution.
  ///
  /// In en, this message translates to:
  /// **'Max Resolution'**
  String get settingsMaxResolution;

  /// No description provided for @settingsMaxResolutionDesc.
  ///
  /// In en, this message translates to:
  /// **'Hide streams with a resolution higher than the selected one.'**
  String get settingsMaxResolutionDesc;

  /// No description provided for @settingsTotalDocSize.
  ///
  /// In en, this message translates to:
  /// **'Total Document Size'**
  String get settingsTotalDocSize;

  /// No description provided for @settingsTotalDocSizeDesc.
  ///
  /// In en, this message translates to:
  /// **'Total size of all your stored data.'**
  String get settingsTotalDocSizeDesc;

  /// No description provided for @settingsUserProfile.
  ///
  /// In en, this message translates to:
  /// **'User Library'**
  String get settingsUserProfile;

  /// No description provided for @settingsWatchedMovies.
  ///
  /// In en, this message translates to:
  /// **'Watched Movies'**
  String get settingsWatchedMovies;

  /// No description provided for @settingsWatchedSeries.
  ///
  /// In en, this message translates to:
  /// **'Watched Series'**
  String get settingsWatchedSeries;

  /// No description provided for @settingsLists.
  ///
  /// In en, this message translates to:
  /// **'Lists'**
  String get settingsLists;

  /// No description provided for @settingsAggregatedStats.
  ///
  /// In en, this message translates to:
  /// **'Aggregated Stats'**
  String get settingsAggregatedStats;

  /// No description provided for @settingsSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get settingsSave;

  /// No description provided for @settingsSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get settingsSaved;

  /// No description provided for @settingsBack.
  ///
  /// In en, this message translates to:
  /// **'Back to Settings'**
  String get settingsBack;

  /// No description provided for @settingsLogout.
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get settingsLogout;

  /// No description provided for @settingsProfile.
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get settingsProfile;

  /// No description provided for @profileOverview.
  ///
  /// In en, this message translates to:
  /// **'OVERVIEW'**
  String get profileOverview;

  /// No description provided for @profileCollections.
  ///
  /// In en, this message translates to:
  /// **'COLLECTIONS'**
  String get profileCollections;

  /// No description provided for @profileUserDashboard.
  ///
  /// In en, this message translates to:
  /// **'User Library'**
  String get profileUserDashboard;

  /// No description provided for @profileErrorLoading.
  ///
  /// In en, this message translates to:
  /// **'Error loading library'**
  String get profileErrorLoading;

  /// No description provided for @profileMemberSince.
  ///
  /// In en, this message translates to:
  /// **'Member since {year}'**
  String profileMemberSince(Object year);

  /// No description provided for @navLiveTV.
  ///
  /// In en, this message translates to:
  /// **'Live TV'**
  String get navLiveTV;

  /// No description provided for @liveTvTitle.
  ///
  /// In en, this message translates to:
  /// **'Live TV'**
  String get liveTvTitle;

  /// No description provided for @liveTvSelectChannel.
  ///
  /// In en, this message translates to:
  /// **'Select a channel to start watching'**
  String get liveTvSelectChannel;

  /// No description provided for @liveTvNoEpg.
  ///
  /// In en, this message translates to:
  /// **'No program information available'**
  String get liveTvNoEpg;

  /// No description provided for @liveTvLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading channels...'**
  String get liveTvLoading;

  /// No description provided for @liveTvError.
  ///
  /// In en, this message translates to:
  /// **'Failed to load channels'**
  String get liveTvError;

  /// No description provided for @liveTvStreamUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Stream unavailable'**
  String get liveTvStreamUnavailable;

  /// No description provided for @liveTvStreamUnavailableHint.
  ///
  /// In en, this message translates to:
  /// **'This channel may be offline or not available in your country.'**
  String get liveTvStreamUnavailableHint;

  /// No description provided for @liveTvAllChannels.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get liveTvAllChannels;

  /// No description provided for @liveTvHd.
  ///
  /// In en, this message translates to:
  /// **'HD'**
  String get liveTvHd;

  /// No description provided for @liveTvNoChannels.
  ///
  /// In en, this message translates to:
  /// **'No channels found'**
  String get liveTvNoChannels;

  /// No description provided for @liveTvSearchPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Search channels...'**
  String get liveTvSearchPlaceholder;

  /// No description provided for @settingsLiveTv.
  ///
  /// In en, this message translates to:
  /// **'Live TV'**
  String get settingsLiveTv;

  /// No description provided for @settingsLiveTvRewind.
  ///
  /// In en, this message translates to:
  /// **'Rewind length'**
  String get settingsLiveTvRewind;

  /// No description provided for @settingsLiveTvRewindDesc.
  ///
  /// In en, this message translates to:
  /// **'How far back you can go in a live channel. A device with little free memory keeps less.'**
  String get settingsLiveTvRewindDesc;

  /// No description provided for @settingsLiveTvRewindMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String settingsLiveTvRewindMinutes(int minutes);

  /// No description provided for @settingsShowSportSchedule.
  ///
  /// In en, this message translates to:
  /// **'Show Sport Schedule on Home'**
  String get settingsShowSportSchedule;

  /// No description provided for @settingsShowSportScheduleDesc.
  ///
  /// In en, this message translates to:
  /// **'Show upcoming televised sports below Continue Watching.'**
  String get settingsShowSportScheduleDesc;

  /// No description provided for @settingsNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get settingsNone;

  /// No description provided for @liveTvCategories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get liveTvCategories;

  /// No description provided for @liveTvProviders.
  ///
  /// In en, this message translates to:
  /// **'Providers'**
  String get liveTvProviders;

  /// No description provided for @liveTvBrowse.
  ///
  /// In en, this message translates to:
  /// **'Browse'**
  String get liveTvBrowse;

  /// No description provided for @liveTvGroupMode.
  ///
  /// In en, this message translates to:
  /// **'Grouping'**
  String get liveTvGroupMode;

  /// No description provided for @agendaTitle.
  ///
  /// In en, this message translates to:
  /// **'Agenda'**
  String get agendaTitle;

  /// No description provided for @agendaSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Upcoming releases from your library'**
  String get agendaSubtitle;

  /// No description provided for @agendaLoading.
  ///
  /// In en, this message translates to:
  /// **'Checking for updates...'**
  String get agendaLoading;

  /// No description provided for @agendaNoEvents.
  ///
  /// In en, this message translates to:
  /// **'No upcoming releases found'**
  String get agendaNoEvents;

  /// No description provided for @agendaToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get agendaToday;

  /// No description provided for @agendaTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get agendaTomorrow;

  /// No description provided for @agendaThisWeek.
  ///
  /// In en, this message translates to:
  /// **'This Week'**
  String get agendaThisWeek;

  /// No description provided for @agendaNextWeek.
  ///
  /// In en, this message translates to:
  /// **'Next Week'**
  String get agendaNextWeek;

  /// No description provided for @agendaLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get agendaLater;

  /// No description provided for @agendaMovie.
  ///
  /// In en, this message translates to:
  /// **'Movie'**
  String get agendaMovie;

  /// No description provided for @agendaSeries.
  ///
  /// In en, this message translates to:
  /// **'Series'**
  String get agendaSeries;

  /// No description provided for @agendaRecentlyReleased.
  ///
  /// In en, this message translates to:
  /// **'Recently Released'**
  String get agendaRecentlyReleased;

  /// No description provided for @agendaTbd.
  ///
  /// In en, this message translates to:
  /// **'TBD / Coming Soon'**
  String get agendaTbd;

  /// No description provided for @agendaTbdLabel.
  ///
  /// In en, this message translates to:
  /// **'TBD'**
  String get agendaTbdLabel;

  /// No description provided for @updateAvailableMessage.
  ///
  /// In en, this message translates to:
  /// **'Version {version} is available: Settings → Info & Updates'**
  String updateAvailableMessage(Object version);

  /// No description provided for @updateInstalledVersion.
  ///
  /// In en, this message translates to:
  /// **'Installed version'**
  String get updateInstalledVersion;

  /// No description provided for @updateNewVersion.
  ///
  /// In en, this message translates to:
  /// **'New version'**
  String get updateNewVersion;

  /// No description provided for @updateCheck.
  ///
  /// In en, this message translates to:
  /// **'Check for updates'**
  String get updateCheck;

  /// No description provided for @updateChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking for updates...'**
  String get updateChecking;

  /// No description provided for @updateWhatsNew.
  ///
  /// In en, this message translates to:
  /// **'What\'s new'**
  String get updateWhatsNew;

  /// No description provided for @updateNow.
  ///
  /// In en, this message translates to:
  /// **'Update Now'**
  String get updateNow;

  /// No description provided for @downloadingUpdate.
  ///
  /// In en, this message translates to:
  /// **'Downloading update {progress}%'**
  String downloadingUpdate(Object progress);

  /// No description provided for @updateFailed.
  ///
  /// In en, this message translates to:
  /// **'Update failed. Please try again later.'**
  String get updateFailed;

  /// No description provided for @updateNoCompatibleApk.
  ///
  /// In en, this message translates to:
  /// **'No compatible update found for your device architecture ({abi})'**
  String updateNoCompatibleApk(Object abi);

  /// No description provided for @updateUpToDate.
  ///
  /// In en, this message translates to:
  /// **'App is up to date'**
  String get updateUpToDate;

  /// No description provided for @updateCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel Update'**
  String get updateCancel;

  /// No description provided for @updateNetworkError.
  ///
  /// In en, this message translates to:
  /// **'Network error during update. Please check your connection.'**
  String get updateNetworkError;

  /// No description provided for @updateStorageError.
  ///
  /// In en, this message translates to:
  /// **'Not enough storage space to download the update.'**
  String get updateStorageError;

  /// No description provided for @updateSourceError.
  ///
  /// In en, this message translates to:
  /// **'The update source is currently unavailable.'**
  String get updateSourceError;

  /// No description provided for @updateIntegrityError.
  ///
  /// In en, this message translates to:
  /// **'The downloaded update could not be verified, so it was not installed.'**
  String get updateIntegrityError;

  /// No description provided for @updateFolderNotWritable.
  ///
  /// In en, this message translates to:
  /// **'Cinemuse can\'t update itself in this folder. Move the Cinemuse folder somewhere you own (for example Documents), or download the update from GitHub.'**
  String get updateFolderNotWritable;

  /// No description provided for @updateAlreadyRunning.
  ///
  /// In en, this message translates to:
  /// **'An update is already in progress.'**
  String get updateAlreadyRunning;

  /// No description provided for @updatePermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Cinemuse needs permission to install apps. Allow it in Settings, then try again.'**
  String get updatePermissionDenied;

  /// No description provided for @updateRequiredTitle.
  ///
  /// In en, this message translates to:
  /// **'Update required'**
  String get updateRequiredTitle;

  /// No description provided for @updateRequiredMessage.
  ///
  /// In en, this message translates to:
  /// **'This version of Cinemuse is too old to work with your account. Update the app to keep using it.'**
  String get updateRequiredMessage;

  /// No description provided for @menuMoreOptions.
  ///
  /// In en, this message translates to:
  /// **'More Options'**
  String get menuMoreOptions;

  /// No description provided for @menuAddToWatchlist.
  ///
  /// In en, this message translates to:
  /// **'Add to Watchlist'**
  String get menuAddToWatchlist;

  /// No description provided for @menuRemoveFromWatchlist.
  ///
  /// In en, this message translates to:
  /// **'Remove from Watchlist'**
  String get menuRemoveFromWatchlist;

  /// No description provided for @watchlistAdded.
  ///
  /// In en, this message translates to:
  /// **'Added to Watchlist'**
  String get watchlistAdded;

  /// No description provided for @watchlistRemoved.
  ///
  /// In en, this message translates to:
  /// **'Removed from Watchlist'**
  String get watchlistRemoved;

  /// No description provided for @cardInWatchlist.
  ///
  /// In en, this message translates to:
  /// **'In Watchlist'**
  String get cardInWatchlist;

  /// No description provided for @cardInFavorites.
  ///
  /// In en, this message translates to:
  /// **'In Favorites'**
  String get cardInFavorites;

  /// No description provided for @menuAddToFavorites.
  ///
  /// In en, this message translates to:
  /// **'Add to Favorites'**
  String get menuAddToFavorites;

  /// No description provided for @menuRemoveFromFavorites.
  ///
  /// In en, this message translates to:
  /// **'Remove from Favorites'**
  String get menuRemoveFromFavorites;

  /// No description provided for @menuRemoveFromList.
  ///
  /// In en, this message translates to:
  /// **'Remove from List'**
  String get menuRemoveFromList;

  /// No description provided for @menuMarkAsWatched.
  ///
  /// In en, this message translates to:
  /// **'Mark as Watched'**
  String get menuMarkAsWatched;

  /// No description provided for @menuMarkAsUnwatched.
  ///
  /// In en, this message translates to:
  /// **'Mark as Unwatched'**
  String get menuMarkAsUnwatched;

  /// No description provided for @menuShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get menuShare;

  /// No description provided for @menuResume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get menuResume;

  /// No description provided for @menuRestart.
  ///
  /// In en, this message translates to:
  /// **'Restart'**
  String get menuRestart;

  /// No description provided for @menuClearProgress.
  ///
  /// In en, this message translates to:
  /// **'Clear Progress'**
  String get menuClearProgress;

  /// No description provided for @menuMarkWatchedNow.
  ///
  /// In en, this message translates to:
  /// **'Mark as watched (now)'**
  String get menuMarkWatchedNow;

  /// No description provided for @menuMarkWatchedCustomDate.
  ///
  /// In en, this message translates to:
  /// **'Mark as watched (custom date)'**
  String get menuMarkWatchedCustomDate;

  /// No description provided for @menuPlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get menuPlay;

  /// No description provided for @menuStopWatching.
  ///
  /// In en, this message translates to:
  /// **'Stop Watching'**
  String get menuStopWatching;

  /// No description provided for @menuCancelRewatch.
  ///
  /// In en, this message translates to:
  /// **'Cancel Rewatch'**
  String get menuCancelRewatch;

  /// No description provided for @menuRemoveCachedProvider.
  ///
  /// In en, this message translates to:
  /// **'Remove Cached Stream'**
  String get menuRemoveCachedProvider;

  /// No description provided for @menuManageWatchHistory.
  ///
  /// In en, this message translates to:
  /// **'Manage Watch History'**
  String get menuManageWatchHistory;

  /// No description provided for @liveTvTabAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get liveTvTabAll;

  /// No description provided for @liveTvTabFavorites.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get liveTvTabFavorites;

  /// No description provided for @liveTvTabRecents.
  ///
  /// In en, this message translates to:
  /// **'Recents'**
  String get liveTvTabRecents;

  /// No description provided for @liveTvFilterChannels.
  ///
  /// In en, this message translates to:
  /// **'Filter Channels'**
  String get liveTvFilterChannels;

  /// No description provided for @liveTvGroupBy.
  ///
  /// In en, this message translates to:
  /// **'Group by'**
  String get liveTvGroupBy;

  /// No description provided for @liveTvSubProvider.
  ///
  /// In en, this message translates to:
  /// **'Sub-provider'**
  String get liveTvSubProvider;

  /// No description provided for @liveTvApplyFilters.
  ///
  /// In en, this message translates to:
  /// **'Apply Filters'**
  String get liveTvApplyFilters;

  /// No description provided for @liveTvClearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear Filters'**
  String get liveTvClearFilters;

  /// No description provided for @liveTvAddedToFavorites.
  ///
  /// In en, this message translates to:
  /// **'Added to favorites'**
  String get liveTvAddedToFavorites;

  /// No description provided for @liveTvRemovedFromFavorites.
  ///
  /// In en, this message translates to:
  /// **'Removed from favorites'**
  String get liveTvRemovedFromFavorites;

  /// No description provided for @liveTvNoFavorites.
  ///
  /// In en, this message translates to:
  /// **'No favorite channels yet'**
  String get liveTvNoFavorites;

  /// No description provided for @liveTvNoFavoritesHint.
  ///
  /// In en, this message translates to:
  /// **'Long-press a channel to add it to favorites'**
  String get liveTvNoFavoritesHint;

  /// No description provided for @liveTvNoRecents.
  ///
  /// In en, this message translates to:
  /// **'No recently watched channels'**
  String get liveTvNoRecents;

  /// No description provided for @liveTvPlaylistsDesc.
  ///
  /// In en, this message translates to:
  /// **'The Cinemuse channels, plus your own M3U/JSON playlists from links or files.'**
  String get liveTvPlaylistsDesc;

  /// No description provided for @liveTvCinemuseChannels.
  ///
  /// In en, this message translates to:
  /// **'Free-to-air channels'**
  String get liveTvCinemuseChannels;

  /// No description provided for @liveTvTypeBuiltIn.
  ///
  /// In en, this message translates to:
  /// **'Built-in'**
  String get liveTvTypeBuiltIn;

  /// No description provided for @liveTvAddUrl.
  ///
  /// In en, this message translates to:
  /// **'Add URL'**
  String get liveTvAddUrl;

  /// No description provided for @liveTvAddFile.
  ///
  /// In en, this message translates to:
  /// **'Add File'**
  String get liveTvAddFile;

  /// No description provided for @liveTvAddRemotePlaylist.
  ///
  /// In en, this message translates to:
  /// **'Add Remote Playlist'**
  String get liveTvAddRemotePlaylist;

  /// No description provided for @liveTvPlaylistName.
  ///
  /// In en, this message translates to:
  /// **'Playlist Name'**
  String get liveTvPlaylistName;

  /// No description provided for @liveTvPlaylistUrl.
  ///
  /// In en, this message translates to:
  /// **'Playlist URL'**
  String get liveTvPlaylistUrl;

  /// No description provided for @liveTvPlaylistFormat.
  ///
  /// In en, this message translates to:
  /// **'Format'**
  String get liveTvPlaylistFormat;

  /// No description provided for @liveTvOpenFileLocation.
  ///
  /// In en, this message translates to:
  /// **'Open File Location'**
  String get liveTvOpenFileLocation;

  /// No description provided for @liveTvOpenLink.
  ///
  /// In en, this message translates to:
  /// **'Open Link'**
  String get liveTvOpenLink;

  /// No description provided for @liveTvManagePlaylists.
  ///
  /// In en, this message translates to:
  /// **'Manage Playlists'**
  String get liveTvManagePlaylists;

  /// No description provided for @liveTvTypeM3uFile.
  ///
  /// In en, this message translates to:
  /// **'M3U File'**
  String get liveTvTypeM3uFile;

  /// No description provided for @liveTvTypeJsonFile.
  ///
  /// In en, this message translates to:
  /// **'JSON File'**
  String get liveTvTypeJsonFile;

  /// No description provided for @liveTvTypeM3uUrl.
  ///
  /// In en, this message translates to:
  /// **'M3U URL'**
  String get liveTvTypeM3uUrl;

  /// No description provided for @liveTvTypeJsonUrl.
  ///
  /// In en, this message translates to:
  /// **'JSON URL'**
  String get liveTvTypeJsonUrl;

  /// No description provided for @liveTvPlaylists.
  ///
  /// In en, this message translates to:
  /// **'Playlists & EPGs'**
  String get liveTvPlaylists;

  /// No description provided for @liveTvFilterAndPlaylists.
  ///
  /// In en, this message translates to:
  /// **'Filter & Playlists'**
  String get liveTvFilterAndPlaylists;

  /// No description provided for @liveTvEpgSection.
  ///
  /// In en, this message translates to:
  /// **'TV Guide (EPG)'**
  String get liveTvEpgSection;

  /// No description provided for @liveTvCinemuseGuide.
  ///
  /// In en, this message translates to:
  /// **'Guide of the free-to-air channels'**
  String get liveTvCinemuseGuide;

  /// No description provided for @liveTvAddRemoteGuide.
  ///
  /// In en, this message translates to:
  /// **'Add Remote Guide'**
  String get liveTvAddRemoteGuide;

  /// No description provided for @liveTvGuideName.
  ///
  /// In en, this message translates to:
  /// **'Guide Name'**
  String get liveTvGuideName;

  /// No description provided for @liveTvGuideUrl.
  ///
  /// In en, this message translates to:
  /// **'Guide URL'**
  String get liveTvGuideUrl;

  /// No description provided for @liveTvTypeXmltvFile.
  ///
  /// In en, this message translates to:
  /// **'XMLTV File'**
  String get liveTvTypeXmltvFile;

  /// No description provided for @liveTvTypeXmltvUrl.
  ///
  /// In en, this message translates to:
  /// **'XMLTV URL'**
  String get liveTvTypeXmltvUrl;

  /// No description provided for @liveTvPlaylistsTitle.
  ///
  /// In en, this message translates to:
  /// **'Playlists'**
  String get liveTvPlaylistsTitle;

  /// No description provided for @liveTvRefreshAll.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get liveTvRefreshAll;

  /// No description provided for @liveTvRefreshed.
  ///
  /// In en, this message translates to:
  /// **'Playlists and guides refreshed'**
  String get liveTvRefreshed;

  /// No description provided for @liveTvSourceRemoved.
  ///
  /// In en, this message translates to:
  /// **'{name} removed'**
  String liveTvSourceRemoved(Object name);

  /// No description provided for @liveTvCouldNotLoad.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load: {details}'**
  String liveTvCouldNotLoad(Object details);

  /// No description provided for @liveTvFailedPlaylist.
  ///
  /// In en, this message translates to:
  /// **'{name} (playlist)'**
  String liveTvFailedPlaylist(Object name);

  /// No description provided for @liveTvFailedGuide.
  ///
  /// In en, this message translates to:
  /// **'{name} (EPG)'**
  String liveTvFailedGuide(Object name);

  /// No description provided for @liveTvSavedGuideShown.
  ///
  /// In en, this message translates to:
  /// **'Showing the saved guide. Couldn\'t update: {details}'**
  String liveTvSavedGuideShown(Object details);

  /// No description provided for @liveTvSavedChannelsShown.
  ///
  /// In en, this message translates to:
  /// **'Showing the saved channels. Couldn\'t update: {details}'**
  String liveTvSavedChannelsShown(Object details);

  /// No description provided for @liveTvNoChannelsInIt.
  ///
  /// In en, this message translates to:
  /// **'No channels found in it.'**
  String get liveTvNoChannelsInIt;

  /// No description provided for @liveTvNoProgrammesInIt.
  ///
  /// In en, this message translates to:
  /// **'No programmes found in it.'**
  String get liveTvNoProgrammesInIt;

  /// No description provided for @liveTvFileNotFound.
  ///
  /// In en, this message translates to:
  /// **'The file can\'t be found.'**
  String get liveTvFileNotFound;

  /// No description provided for @tvTimeComments.
  ///
  /// In en, this message translates to:
  /// **'Comments'**
  String get tvTimeComments;

  /// No description provided for @tvTimeNoComments.
  ///
  /// In en, this message translates to:
  /// **'No comments yet.'**
  String get tvTimeNoComments;

  /// No description provided for @commentsLoadMore.
  ///
  /// In en, this message translates to:
  /// **'Load more comments'**
  String get commentsLoadMore;

  /// No description provided for @tvTimeReplies.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} reply} other{{count} replies}}'**
  String tvTimeReplies(int count);

  /// No description provided for @tvTimeLoadingComments.
  ///
  /// In en, this message translates to:
  /// **'Loading comments...'**
  String get tvTimeLoadingComments;

  /// No description provided for @tvTimeCommentsError.
  ///
  /// In en, this message translates to:
  /// **'Could not load comments.'**
  String get tvTimeCommentsError;

  /// No description provided for @commentsSpoilerWarning.
  ///
  /// In en, this message translates to:
  /// **'Spoiler Warning'**
  String get commentsSpoilerWarning;

  /// No description provided for @commentsTapToReveal.
  ///
  /// In en, this message translates to:
  /// **'Tap to reveal'**
  String get commentsTapToReveal;

  /// No description provided for @commentsSortMostLiked.
  ///
  /// In en, this message translates to:
  /// **'Most Liked'**
  String get commentsSortMostLiked;

  /// No description provided for @commentsSortRecent.
  ///
  /// In en, this message translates to:
  /// **'Recent'**
  String get commentsSortRecent;

  /// No description provided for @commentsSortRating.
  ///
  /// In en, this message translates to:
  /// **'Highest Rating'**
  String get commentsSortRating;

  /// No description provided for @commentsFilterAnyLanguage.
  ///
  /// In en, this message translates to:
  /// **'Any Language'**
  String get commentsFilterAnyLanguage;

  /// No description provided for @commentsFilterEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get commentsFilterEnglish;

  /// No description provided for @commentsFilterItalian.
  ///
  /// In en, this message translates to:
  /// **'Italian'**
  String get commentsFilterItalian;

  /// No description provided for @commentsFilterEnIt.
  ///
  /// In en, this message translates to:
  /// **'English + Italian'**
  String get commentsFilterEnIt;

  /// No description provided for @commentsFilterAllSources.
  ///
  /// In en, this message translates to:
  /// **'All Sources'**
  String get commentsFilterAllSources;

  /// No description provided for @commentsSourceLetterboxd.
  ///
  /// In en, this message translates to:
  /// **'Letterboxd'**
  String get commentsSourceLetterboxd;

  /// No description provided for @ownReviewAdd.
  ///
  /// In en, this message translates to:
  /// **'Add a review'**
  String get ownReviewAdd;

  /// No description provided for @ownReviewEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit review'**
  String get ownReviewEdit;

  /// No description provided for @ownReviewNotWatched.
  ///
  /// In en, this message translates to:
  /// **'Mark as watched to review'**
  String get ownReviewNotWatched;

  /// No description provided for @ownReviewEditorTitle.
  ///
  /// In en, this message translates to:
  /// **'Your review'**
  String get ownReviewEditorTitle;

  /// No description provided for @ownReviewScoreField.
  ///
  /// In en, this message translates to:
  /// **'Your score'**
  String get ownReviewScoreField;

  /// No description provided for @ownReviewScoreLabel.
  ///
  /// In en, this message translates to:
  /// **'Score {score} out of 10'**
  String ownReviewScoreLabel(int score);

  /// No description provided for @ownReviewTextField.
  ///
  /// In en, this message translates to:
  /// **'Review (optional)'**
  String get ownReviewTextField;

  /// No description provided for @ownReviewFormattingHint.
  ///
  /// In en, this message translates to:
  /// **'**bold**, *italics*, - lists and > quotes work'**
  String get ownReviewFormattingHint;

  /// No description provided for @ownReviewSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get ownReviewSave;

  /// No description provided for @ownReviewRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove review'**
  String get ownReviewRemove;

  /// No description provided for @ownReviewRemoved.
  ///
  /// In en, this message translates to:
  /// **'Review removed'**
  String get ownReviewRemoved;

  /// No description provided for @ownReviewChangesDiscarded.
  ///
  /// In en, this message translates to:
  /// **'Changes discarded'**
  String get ownReviewChangesDiscarded;

  /// No description provided for @ownReviewLoadError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your review'**
  String get ownReviewLoadError;

  /// No description provided for @settingsSearchPreferences.
  ///
  /// In en, this message translates to:
  /// **'Search Preferences'**
  String get settingsSearchPreferences;

  /// No description provided for @settingsAutoSkipProviders.
  ///
  /// In en, this message translates to:
  /// **'Auto-Skip Slow Providers'**
  String get settingsAutoSkipProviders;

  /// No description provided for @settingsAutoSkipProvidersDesc.
  ///
  /// In en, this message translates to:
  /// **'Skip streaming providers that take longer than 10 seconds to respond.'**
  String get settingsAutoSkipProvidersDesc;

  /// No description provided for @profileRecentMovies.
  ///
  /// In en, this message translates to:
  /// **'Recent Movies'**
  String get profileRecentMovies;

  /// No description provided for @profileRecentSeries.
  ///
  /// In en, this message translates to:
  /// **'Recent Series'**
  String get profileRecentSeries;

  /// No description provided for @statsTimeBreakdown.
  ///
  /// In en, this message translates to:
  /// **'Time Breakdown'**
  String get statsTimeBreakdown;

  /// No description provided for @statsAllTime.
  ///
  /// In en, this message translates to:
  /// **'All Time'**
  String get statsAllTime;

  /// No description provided for @statsMovies.
  ///
  /// In en, this message translates to:
  /// **'Movies'**
  String get statsMovies;

  /// No description provided for @statsSeries.
  ///
  /// In en, this message translates to:
  /// **'Series'**
  String get statsSeries;

  /// No description provided for @statsLast7Days.
  ///
  /// In en, this message translates to:
  /// **'Last 7 Days'**
  String get statsLast7Days;

  /// No description provided for @statsLast30Days.
  ///
  /// In en, this message translates to:
  /// **'Last 30 Days'**
  String get statsLast30Days;

  /// No description provided for @statsLastYear.
  ///
  /// In en, this message translates to:
  /// **'Last Year'**
  String get statsLastYear;

  /// No description provided for @statsMoviesStats.
  ///
  /// In en, this message translates to:
  /// **'Movies Stats'**
  String get statsMoviesStats;

  /// No description provided for @statsSeriesStats.
  ///
  /// In en, this message translates to:
  /// **'Series Stats'**
  String get statsSeriesStats;

  /// No description provided for @statsEpisodes.
  ///
  /// In en, this message translates to:
  /// **'Episodes'**
  String get statsEpisodes;

  /// No description provided for @statsSeasons.
  ///
  /// In en, this message translates to:
  /// **'Seasons'**
  String get statsSeasons;

  /// No description provided for @statsTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get statsTime;

  /// No description provided for @detailsCreatorsAndDirectors.
  ///
  /// In en, this message translates to:
  /// **'Creators & Directors'**
  String get detailsCreatorsAndDirectors;

  /// No description provided for @detailsDirector.
  ///
  /// In en, this message translates to:
  /// **'Director'**
  String get detailsDirector;

  /// No description provided for @detailsCreator.
  ///
  /// In en, this message translates to:
  /// **'Creator'**
  String get detailsCreator;

  /// No description provided for @detailsWriter.
  ///
  /// In en, this message translates to:
  /// **'Writer'**
  String get detailsWriter;

  /// No description provided for @detailsWriters.
  ///
  /// In en, this message translates to:
  /// **'Writers'**
  String get detailsWriters;

  /// No description provided for @detailsPeople.
  ///
  /// In en, this message translates to:
  /// **'Cast & Crew'**
  String get detailsPeople;

  /// No description provided for @detailsSectionCrew.
  ///
  /// In en, this message translates to:
  /// **'CREW'**
  String get detailsSectionCrew;

  /// No description provided for @detailsSectionCast.
  ///
  /// In en, this message translates to:
  /// **'CAST'**
  String get detailsSectionCast;

  /// No description provided for @detailsTvTimeComments.
  ///
  /// In en, this message translates to:
  /// **'Comments'**
  String get detailsTvTimeComments;

  /// No description provided for @detailsExternalLinks.
  ///
  /// In en, this message translates to:
  /// **'External Links'**
  String get detailsExternalLinks;

  /// No description provided for @detailsTrack.
  ///
  /// In en, this message translates to:
  /// **'Track'**
  String get detailsTrack;

  /// No description provided for @detailsWatched.
  ///
  /// In en, this message translates to:
  /// **'Watched'**
  String get detailsWatched;

  /// No description provided for @detailsWatchedCount.
  ///
  /// In en, this message translates to:
  /// **'Watched x{count}'**
  String detailsWatchedCount(int count);

  /// No description provided for @detailsUpToDate.
  ///
  /// In en, this message translates to:
  /// **'Up to date'**
  String get detailsUpToDate;

  /// No description provided for @detailsUpToDateCount.
  ///
  /// In en, this message translates to:
  /// **'Up to date x{count}'**
  String detailsUpToDateCount(int count);

  /// No description provided for @detailsFinishSeries.
  ///
  /// In en, this message translates to:
  /// **'Finish Series'**
  String get detailsFinishSeries;

  /// No description provided for @commonNoContent.
  ///
  /// In en, this message translates to:
  /// **'No content available'**
  String get commonNoContent;

  /// No description provided for @commonStopCasting.
  ///
  /// In en, this message translates to:
  /// **'Stop casting'**
  String get commonStopCasting;

  /// No description provided for @castConnectDevice.
  ///
  /// In en, this message translates to:
  /// **'Connect to device'**
  String get castConnectDevice;

  /// No description provided for @castRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get castRefresh;

  /// No description provided for @profileNoRecentItems.
  ///
  /// In en, this message translates to:
  /// **'No recently watched items'**
  String get profileNoRecentItems;

  /// No description provided for @detailsEditList.
  ///
  /// In en, this message translates to:
  /// **'Edit List'**
  String get detailsEditList;

  /// No description provided for @detailsDeleteList.
  ///
  /// In en, this message translates to:
  /// **'Delete List'**
  String get detailsDeleteList;

  /// No description provided for @detailsTvTimeCommentsNotAvailable.
  ///
  /// In en, this message translates to:
  /// **'Comments not available for this media'**
  String get detailsTvTimeCommentsNotAvailable;

  /// No description provided for @detailsTvTimeCommentsNotAvailableSeries.
  ///
  /// In en, this message translates to:
  /// **'Comments not available for this series'**
  String get detailsTvTimeCommentsNotAvailableSeries;

  /// No description provided for @detailsFailedLoadCollection.
  ///
  /// In en, this message translates to:
  /// **'Failed to load collection details'**
  String get detailsFailedLoadCollection;

  /// No description provided for @detailsFeaturedCritic.
  ///
  /// In en, this message translates to:
  /// **'Featured Critic'**
  String get detailsFeaturedCritic;

  /// No description provided for @offlineBannerTitle.
  ///
  /// In en, this message translates to:
  /// **'Offline Mode'**
  String get offlineBannerTitle;

  /// No description provided for @offlineBannerMessage.
  ///
  /// In en, this message translates to:
  /// **'Showing locally cached content only.'**
  String get offlineBannerMessage;

  /// No description provided for @castSearching.
  ///
  /// In en, this message translates to:
  /// **'Searching for devices...'**
  String get castSearching;

  /// No description provided for @castCastingTo.
  ///
  /// In en, this message translates to:
  /// **'Casting to {deviceName}'**
  String castCastingTo(String deviceName);

  /// No description provided for @castConnecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting to {deviceName}...'**
  String castConnecting(String deviceName);

  /// No description provided for @castUnsupportedSource.
  ///
  /// In en, this message translates to:
  /// **'This source can\'t be cast. Playing on this device instead.'**
  String get castUnsupportedSource;

  /// No description provided for @castConnectionLost.
  ///
  /// In en, this message translates to:
  /// **'Disconnected from {deviceName}'**
  String castConnectionLost(String deviceName);

  /// No description provided for @castSeasonEpisode.
  ///
  /// In en, this message translates to:
  /// **'Season {season} • Episode {episode}'**
  String castSeasonEpisode(int season, int episode);

  /// No description provided for @statsDaysHours.
  ///
  /// In en, this message translates to:
  /// **'{days}d {hours}h'**
  String statsDaysHours(int days, int hours);

  /// No description provided for @listWatchLater.
  ///
  /// In en, this message translates to:
  /// **'Watch Later'**
  String get listWatchLater;

  /// No description provided for @listFavorites.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get listFavorites;

  /// No description provided for @listYourQueue.
  ///
  /// In en, this message translates to:
  /// **'Your queue'**
  String get listYourQueue;

  /// No description provided for @listCuratedPicks.
  ///
  /// In en, this message translates to:
  /// **'Your curated picks'**
  String get listCuratedPicks;

  /// No description provided for @listDropped.
  ///
  /// In en, this message translates to:
  /// **'Dropped'**
  String get listDropped;

  /// No description provided for @listDroppedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Titles you interrupted.'**
  String get listDroppedSubtitle;

  /// No description provided for @menuRestoreContinueWatching.
  ///
  /// In en, this message translates to:
  /// **'Restore to Continue Watching'**
  String get menuRestoreContinueWatching;

  /// No description provided for @listUntitled.
  ///
  /// In en, this message translates to:
  /// **'Untitled List'**
  String get listUntitled;

  /// No description provided for @listNameHint.
  ///
  /// In en, this message translates to:
  /// **'List Name'**
  String get listNameHint;

  /// No description provided for @listDescriptionHint.
  ///
  /// In en, this message translates to:
  /// **'Add a description...'**
  String get listDescriptionHint;

  /// No description provided for @listItemsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} item} other{{count} items}}'**
  String listItemsCount(int count);

  /// No description provided for @listEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'This list is empty'**
  String get listEmptyTitle;

  /// No description provided for @listEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Add media from the details page'**
  String get listEmptyMessage;

  /// No description provided for @collectionTitleFallback.
  ///
  /// In en, this message translates to:
  /// **'Collection'**
  String get collectionTitleFallback;

  /// No description provided for @collectionSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Movie Collection'**
  String get collectionSubtitle;

  /// No description provided for @menuOpenList.
  ///
  /// In en, this message translates to:
  /// **'Open List'**
  String get menuOpenList;

  /// No description provided for @listPinToHome.
  ///
  /// In en, this message translates to:
  /// **'Pin to Home'**
  String get listPinToHome;

  /// No description provided for @listUnpinFromHome.
  ///
  /// In en, this message translates to:
  /// **'Unpin from Home'**
  String get listUnpinFromHome;

  /// No description provided for @listPinnedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Pinned to Home'**
  String get listPinnedSuccess;

  /// No description provided for @listUnpinnedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Unpinned from Home'**
  String get listUnpinnedSuccess;

  /// No description provided for @playerLiveSources.
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get playerLiveSources;

  /// No description provided for @playerPictureSize.
  ///
  /// In en, this message translates to:
  /// **'Quality'**
  String get playerPictureSize;

  /// No description provided for @playerPictureSizeSuggestLower.
  ///
  /// In en, this message translates to:
  /// **'The stream keeps stopping. Try a lower quality in the Quality menu.'**
  String get playerPictureSizeSuggestLower;

  /// No description provided for @playerActiveSource.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get playerActiveSource;

  /// No description provided for @playerSourceFailed.
  ///
  /// In en, this message translates to:
  /// **'Unavailable'**
  String get playerSourceFailed;

  /// No description provided for @watchHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Watch History'**
  String get watchHistoryTitle;

  /// No description provided for @watchHistorySubtitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 title} other{{count} titles}}'**
  String watchHistorySubtitle(int count);

  /// No description provided for @watchHistoryFilteredCount.
  ///
  /// In en, this message translates to:
  /// **'{filtered} of {total, plural, =1{1 title} other{{total} titles}}'**
  String watchHistoryFilteredCount(int filtered, int total);

  /// No description provided for @watchHistoryBreakdown.
  ///
  /// In en, this message translates to:
  /// **'{movies, plural, =1{1 movie} other{{movies} movies}}, {series, plural, =1{1 series} other{{series} series}}'**
  String watchHistoryBreakdown(int movies, int series);

  /// No description provided for @watchHistoryMoviesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 movie} other{{count} movies}}'**
  String watchHistoryMoviesCount(int count);

  /// No description provided for @watchHistoryFilteredMoviesCount.
  ///
  /// In en, this message translates to:
  /// **'{filtered} of {total, plural, =1{1 movie} other{{total} movies}}'**
  String watchHistoryFilteredMoviesCount(int filtered, int total);

  /// No description provided for @watchHistorySeriesBreakdown.
  ///
  /// In en, this message translates to:
  /// **'{series, plural, =1{1 series} other{{series} series}}, {seasons, plural, =1{1 season} other{{seasons} seasons}}, {episodes, plural, =1{1 episode} other{{episodes} episodes}}'**
  String watchHistorySeriesBreakdown(int series, int seasons, int episodes);

  /// No description provided for @watchHistoryFilteredSeriesBreakdown.
  ///
  /// In en, this message translates to:
  /// **'{filteredSeries} of {totalSeries, plural, =1{1 series} other{{totalSeries} series}}, {seasons, plural, =1{1 season} other{{seasons} seasons}}, {episodes, plural, =1{1 episode} other{{episodes} episodes}}'**
  String watchHistoryFilteredSeriesBreakdown(
    int filteredSeries,
    int totalSeries,
    int seasons,
    int episodes,
  );

  /// No description provided for @watchHistorySearchPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Search watched titles...'**
  String get watchHistorySearchPlaceholder;

  /// No description provided for @watchHistoryAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get watchHistoryAll;

  /// No description provided for @watchHistoryStatusAll.
  ///
  /// In en, this message translates to:
  /// **'All Statuses'**
  String get watchHistoryStatusAll;

  /// No description provided for @watchHistoryStatusWatching.
  ///
  /// In en, this message translates to:
  /// **'In Progress'**
  String get watchHistoryStatusWatching;

  /// No description provided for @watchHistoryStatusCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get watchHistoryStatusCompleted;

  /// No description provided for @watchHistoryStatusDropped.
  ///
  /// In en, this message translates to:
  /// **'Dropped'**
  String get watchHistoryStatusDropped;

  /// No description provided for @watchHistorySortRecent.
  ///
  /// In en, this message translates to:
  /// **'Recently Watched'**
  String get watchHistorySortRecent;

  /// No description provided for @watchHistorySortTitle.
  ///
  /// In en, this message translates to:
  /// **'Title (A-Z)'**
  String get watchHistorySortTitle;

  /// No description provided for @watchHistoryViewGrid.
  ///
  /// In en, this message translates to:
  /// **'Grid'**
  String get watchHistoryViewGrid;

  /// No description provided for @watchHistoryViewTimeline.
  ///
  /// In en, this message translates to:
  /// **'Timeline'**
  String get watchHistoryViewTimeline;

  /// No description provided for @watchHistoryViewRatings.
  ///
  /// In en, this message translates to:
  /// **'Ratings'**
  String get watchHistoryViewRatings;

  /// No description provided for @watchHistoryRatedCount.
  ///
  /// In en, this message translates to:
  /// **'{rated} rated of {total, plural, =1{1 title} other{{total} titles}}'**
  String watchHistoryRatedCount(int rated, int total);

  /// No description provided for @watchHistoryRatingsEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing rated yet'**
  String get watchHistoryRatingsEmpty;

  /// No description provided for @watchHistoryDateToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get watchHistoryDateToday;

  /// No description provided for @watchHistoryDateYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get watchHistoryDateYesterday;

  /// No description provided for @watchHistoryDateThisWeek.
  ///
  /// In en, this message translates to:
  /// **'This Week'**
  String get watchHistoryDateThisWeek;

  /// No description provided for @watchHistoryDateThisMonth.
  ///
  /// In en, this message translates to:
  /// **'This Month'**
  String get watchHistoryDateThisMonth;

  /// No description provided for @watchHistoryReplay.
  ///
  /// In en, this message translates to:
  /// **'Replay'**
  String get watchHistoryReplay;

  /// No description provided for @seasonEpisodeShort.
  ///
  /// In en, this message translates to:
  /// **'S{season} E{episode}'**
  String seasonEpisodeShort(int season, int episode);

  /// No description provided for @watchHistoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'No watch history found'**
  String get watchHistoryEmpty;

  /// No description provided for @watchHistoryGranularityDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get watchHistoryGranularityDaily;

  /// No description provided for @watchHistoryGranularityMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get watchHistoryGranularityMonthly;

  /// No description provided for @watchHistoryGranularityYearly.
  ///
  /// In en, this message translates to:
  /// **'Yearly'**
  String get watchHistoryGranularityYearly;

  /// No description provided for @watchHistoryStackedEpisodes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 episode} other{{count} episodes}}'**
  String watchHistoryStackedEpisodes(int count);

  /// No description provided for @watchHistoryEpisodeRange.
  ///
  /// In en, this message translates to:
  /// **'S{season} E{start}–E{end}'**
  String watchHistoryEpisodeRange(int season, int start, int end);

  /// No description provided for @watchHistoryMultiSeasonRange.
  ///
  /// In en, this message translates to:
  /// **'S{startSeason} E{startEpisode}–S{endSeason} E{endEpisode}'**
  String watchHistoryMultiSeasonRange(
    int startSeason,
    int startEpisode,
    int endSeason,
    int endEpisode,
  );

  /// No description provided for @watchHistorySeasonRange.
  ///
  /// In en, this message translates to:
  /// **'S{startSeason}–S{endSeason}'**
  String watchHistorySeasonRange(int startSeason, int endSeason);

  /// No description provided for @watchHistoryFiltersTitle.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get watchHistoryFiltersTitle;

  /// No description provided for @watchHistoryResetFilters.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get watchHistoryResetFilters;

  /// No description provided for @watchHistoryApplyFilters.
  ///
  /// In en, this message translates to:
  /// **'Apply Filters'**
  String get watchHistoryApplyFilters;

  /// No description provided for @watchHistoryFilterType.
  ///
  /// In en, this message translates to:
  /// **'Media Type'**
  String get watchHistoryFilterType;

  /// No description provided for @watchHistoryFilterStatus.
  ///
  /// In en, this message translates to:
  /// **'Watch Status'**
  String get watchHistoryFilterStatus;

  /// No description provided for @watchHistoryFilterSort.
  ///
  /// In en, this message translates to:
  /// **'Sort By'**
  String get watchHistoryFilterSort;

  /// No description provided for @watchHistoryFilterGranularity.
  ///
  /// In en, this message translates to:
  /// **'Timeline Grouping'**
  String get watchHistoryFilterGranularity;

  /// No description provided for @watchHistoryActiveFilterCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 filter} other{{count} filters}}'**
  String watchHistoryActiveFilterCount(int count);

  /// No description provided for @liveTvFullWindow.
  ///
  /// In en, this message translates to:
  /// **'Full Window'**
  String get liveTvFullWindow;

  /// No description provided for @liveTvSplitView.
  ///
  /// In en, this message translates to:
  /// **'Split View'**
  String get liveTvSplitView;

  /// No description provided for @liveTvChannels.
  ///
  /// In en, this message translates to:
  /// **'Channels'**
  String get liveTvChannels;

  /// No description provided for @liveTvCloseOverlay.
  ///
  /// In en, this message translates to:
  /// **'Close channel list'**
  String get liveTvCloseOverlay;

  /// No description provided for @liveTvLive.
  ///
  /// In en, this message translates to:
  /// **'Live'**
  String get liveTvLive;

  /// No description provided for @liveTvGoToLive.
  ///
  /// In en, this message translates to:
  /// **'Go to Live'**
  String get liveTvGoToLive;

  /// No description provided for @playerFullscreen.
  ///
  /// In en, this message translates to:
  /// **'Fullscreen'**
  String get playerFullscreen;

  /// No description provided for @playerExitFullscreen.
  ///
  /// In en, this message translates to:
  /// **'Exit fullscreen'**
  String get playerExitFullscreen;

  /// No description provided for @seriesStatusOngoing.
  ///
  /// In en, this message translates to:
  /// **'Ongoing'**
  String get seriesStatusOngoing;

  /// No description provided for @seriesStatusEnded.
  ///
  /// In en, this message translates to:
  /// **'Ended'**
  String get seriesStatusEnded;

  /// No description provided for @seriesStatusCanceled.
  ///
  /// In en, this message translates to:
  /// **'Canceled'**
  String get seriesStatusCanceled;

  /// No description provided for @seriesStatusInProduction.
  ///
  /// In en, this message translates to:
  /// **'In production'**
  String get seriesStatusInProduction;

  /// No description provided for @seriesStatusPlanned.
  ///
  /// In en, this message translates to:
  /// **'Planned'**
  String get seriesStatusPlanned;

  /// No description provided for @seriesStatusPilot.
  ///
  /// In en, this message translates to:
  /// **'Pilot'**
  String get seriesStatusPilot;

  /// No description provided for @settingsAnimeTorrentsDesc.
  ///
  /// In en, this message translates to:
  /// **'Built-in high-quality anime source (torrent)'**
  String get settingsAnimeTorrentsDesc;

  /// No description provided for @settingsMovieSiteDesc.
  ///
  /// In en, this message translates to:
  /// **'Built-in direct streaming source (no debrid needed)'**
  String get settingsMovieSiteDesc;

  /// No description provided for @listCardEmpty.
  ///
  /// In en, this message translates to:
  /// **'No titles yet'**
  String get listCardEmpty;

  /// No description provided for @listCardOpenAll.
  ///
  /// In en, this message translates to:
  /// **'Open to see all the titles'**
  String get listCardOpenAll;

  /// No description provided for @settingsResolutionAny.
  ///
  /// In en, this message translates to:
  /// **'Any'**
  String get settingsResolutionAny;

  /// No description provided for @playerTrackForced.
  ///
  /// In en, this message translates to:
  /// **'Forced'**
  String get playerTrackForced;

  /// No description provided for @playerTrackCc.
  ///
  /// In en, this message translates to:
  /// **'CC'**
  String get playerTrackCc;

  /// No description provided for @playerTrackNumber.
  ///
  /// In en, this message translates to:
  /// **'Track {number}'**
  String playerTrackNumber(String number);

  /// No description provided for @menuViewWatchHistory.
  ///
  /// In en, this message translates to:
  /// **'View Watch History'**
  String get menuViewWatchHistory;

  /// No description provided for @liveTvJumpToNow.
  ///
  /// In en, this message translates to:
  /// **'Jump to Live'**
  String get liveTvJumpToNow;

  /// No description provided for @liveTvTvGuide.
  ///
  /// In en, this message translates to:
  /// **'TV Guide'**
  String get liveTvTvGuide;

  /// No description provided for @liveTvNoProgramDetails.
  ///
  /// In en, this message translates to:
  /// **'No synopsis available for this program.'**
  String get liveTvNoProgramDetails;

  /// No description provided for @liveTvMinutesRemaining.
  ///
  /// In en, this message translates to:
  /// **'{minutes}m remaining'**
  String liveTvMinutesRemaining(int minutes);

  /// No description provided for @playerCached.
  ///
  /// In en, this message translates to:
  /// **'CACHED'**
  String get playerCached;

  /// Error prefix message
  ///
  /// In en, this message translates to:
  /// **'Error: {error}'**
  String playerErrorPrefix(String error);

  /// Explore's heading sentence: what is listed, a movie genre in the plural (g + TMDB's genre number), or movies when no genre is picked
  ///
  /// In en, this message translates to:
  /// **'{genre, select, g28{action movies} g12{adventure movies} g16{animated movies} g35{comedies} g80{crime movies} g99{documentaries} g18{dramas} g10751{family movies} g14{fantasy movies} g36{history movies} g27{horror movies} g10402{music movies} g9648{mysteries} g10749{romance movies} g878{sci-fi movies} g10770{TV movies} g53{thrillers} g10752{war movies} g37{westerns} other{movies}}'**
  String exploreMovieGenres(String genre);

  /// Explore's heading sentence: what is listed, a series genre in the plural (g + TMDB's genre number), or series when no genre is picked
  ///
  /// In en, this message translates to:
  /// **'{genre, select, g10759{action & adventure series} g16{animated series} g35{comedy series} g80{crime series} g99{docuseries} g18{drama series} g10751{family series} g10762{kids\' series} g9648{mystery series} g10765{sci-fi & fantasy series} g10766{soaps} g10768{war & politics series} g37{western series} other{series}}'**
  String exploreSeriesGenres(String genre);

  /// The grammatical gender (masculine, feminine or other) of what is listed: movie or tv, followed by the genre's number when one is picked (movie35 is comedies). It picks the country word's ending in exploreCountries; for two genres, feminine only when both are.
  ///
  /// In en, this message translates to:
  /// **'{what, select, other{other}}'**
  String exploreWhatGender(String what);

  /// Explore's heading sentence: the country word, agreeing with the gender given by exploreWhatGender
  ///
  /// In en, this message translates to:
  /// **'{country, select, IT{Italian} US{American} GB{British} FR{French} ES{Spanish} KR{Korean} JP{Japanese} IN{Indian} DE{German} other{{country}}}'**
  String exploreCountries(String country, String gender);

  /// Only sets the order of the country word and what is listed (Korean thrillers); keep both placeholders and the space
  ///
  /// In en, this message translates to:
  /// **'{country} {what}'**
  String exploreCountryWhatOrder(String country, String what);

  /// Explore's heading sentence, after what is listed, when three or more genres are picked
  ///
  /// In en, this message translates to:
  /// **'in {count} genres'**
  String exploreInGenres(int count);

  /// Explore's heading sentence, after what is listed, when three or more countries are picked
  ///
  /// In en, this message translates to:
  /// **'from {count} countries'**
  String exploreFromCountries(int count);

  /// Explore's heading sentence: the theme, with the word that leads to it; 'gender' (masculine or feminine) is what the sentence lists, for the languages whose words agree with it
  ///
  /// In en, this message translates to:
  /// **'{theme, select, superheroes{about superheroes} heists{about heists} timeTravel{about time travel} trueStories{based on true stories} dystopias{set in a dystopia} comingOfAge{about growing up} roadTrips{about road trips} serialKillers{about serial killers} space{set in space} zombies{about zombies} revenge{about revenge} darkComedies{with dark humor} other{}}'**
  String exploreThemes(String theme, String gender);

  /// Explore's heading sentence, when three or more themes are picked
  ///
  /// In en, this message translates to:
  /// **'about {count} themes'**
  String exploreAboutThemes(int count);

  /// Explore's heading sentence: one service, or two joined by exploreOr
  ///
  /// In en, this message translates to:
  /// **'on {names}'**
  String exploreOnServices(String names);

  /// Explore's heading sentence, when three or more services are picked, or their names are not loaded yet
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{on 1 service} other{on {count} services}}'**
  String exploreOnServiceCount(int count);

  /// Joins two choices of a kind in Explore's heading sentence (comedies or dramas)
  ///
  /// In en, this message translates to:
  /// **'or'**
  String get exploreOr;

  /// Explore's heading sentence: a decade, given by its first year (1990)
  ///
  /// In en, this message translates to:
  /// **'from the {decade}s'**
  String exploreDecade(String decade);

  /// No description provided for @exploreBeforeYear.
  ///
  /// In en, this message translates to:
  /// **'from before {year}'**
  String exploreBeforeYear(String year);

  /// No description provided for @exploreFromYear.
  ///
  /// In en, this message translates to:
  /// **'from {year} on'**
  String exploreFromYear(String year);

  /// No description provided for @exploreUpToYear.
  ///
  /// In en, this message translates to:
  /// **'up to {year}'**
  String exploreUpToYear(String year);

  /// Explore's heading sentence: one year only
  ///
  /// In en, this message translates to:
  /// **'from {year}'**
  String exploreInYear(String year);

  /// No description provided for @exploreYearRange.
  ///
  /// In en, this message translates to:
  /// **'from {from} to {to}'**
  String exploreYearRange(String from, String to);

  /// An Explore category's name, also shown small above the heading sentence
  ///
  /// In en, this message translates to:
  /// **'{category, select, topRated{Top rated} under90{Under 90 minutes} longEpics{Long epics} newThisYear{New this year} classics{Classics before 1970} other{}}'**
  String exploreCategoryName(String category);

  /// Tooltip of the + at the end of Explore's heading sentence
  ///
  /// In en, this message translates to:
  /// **'Add a word'**
  String get exploreAddWord;

  /// Explore's opening heading before its pressable word: 'Explore movies'
  ///
  /// In en, this message translates to:
  /// **'Explore'**
  String get exploreHeadingLead;

  /// The pressable word of Explore's opening heading; pressing it switches between films, series and people
  ///
  /// In en, this message translates to:
  /// **'{type, select, movie{movies} tv{series} person{people} other{}}'**
  String exploreTypeWord(String type);

  /// Explore's opening screen: the services' section title
  ///
  /// In en, this message translates to:
  /// **'Streaming services'**
  String get exploreWallServices;

  /// Explore's opening screen: the categories' section title
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get exploreWallCategories;

  /// Explore's opening screen: the genres' section title
  ///
  /// In en, this message translates to:
  /// **'Genres'**
  String get exploreWallGenres;

  /// Explore's opening screen: the themes' section title
  ///
  /// In en, this message translates to:
  /// **'Themes'**
  String get exploreWallThemes;

  /// Explore's opening screen: the decades' section title
  ///
  /// In en, this message translates to:
  /// **'Decades'**
  String get exploreWallDecades;

  /// Explore's opening screen: the countries' section title
  ///
  /// In en, this message translates to:
  /// **'Countries'**
  String get exploreWallCountries;

  /// A theme's name on its button on Explore's opening screen
  ///
  /// In en, this message translates to:
  /// **'{theme, select, superheroes{Superheroes} heists{Heists} timeTravel{Time travel} trueStories{True stories} dystopias{Dystopias} comingOfAge{Coming of age} roadTrips{Road trips} serialKillers{Serial killers} space{Set in space} zombies{Zombies} revenge{Revenge} darkComedies{Dark comedies} other{}}'**
  String exploreThemeName(String theme);

  /// A country's name on its button on Explore's opening screen
  ///
  /// In en, this message translates to:
  /// **'{country, select, IT{Italy} US{USA} GB{United Kingdom} FR{France} ES{Spain} KR{South Korea} JP{Japan} IN{India} DE{Germany} other{{country}}}'**
  String exploreCountryName(String country);

  /// A decade's button on Explore's opening screen; decade is its first year
  ///
  /// In en, this message translates to:
  /// **'{decade, select, 1960{60s} 1970{70s} 1980{80s} 1990{90s} other{{decade}s}}'**
  String exploreDecadeName(String decade);

  /// The button for every title older than the decades, on Explore's opening screen
  ///
  /// In en, this message translates to:
  /// **'Before {year}'**
  String exploreBeforeYearName(String year);

  /// The name of one of the five words of Explore's sentence, as a title in the words sheet
  ///
  /// In en, this message translates to:
  /// **'{word, select, what{What} country{Country} theme{Theme} service{Service} when{When} other{}}'**
  String exploreWordName(String word);

  /// Explore's words sheet: a word with nothing picked, and the first choice of the From and To year lists
  ///
  /// In en, this message translates to:
  /// **'Any'**
  String get exploreAny;

  /// Explore's words sheet, When: the row that opens the list of the first year
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get exploreFromYearRow;

  /// Explore's words sheet, When: the row that opens the list of the last year
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get exploreToYearRow;

  /// Explore's words sheet: the button that closes it, with how many films the choices find
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Show 1 movie} other{Show {count} movies}}'**
  String exploreShowMovies(int count);

  /// Explore's words sheet: the button that closes it, with how many series the choices find
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Show 1 series} other{Show {count} series}}'**
  String exploreShowSeries(int count);

  /// Explore's words sheet: the closing button while the count is loading or unknown
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get exploreShow;

  /// Explore's words sheet, in the warning colour: the choices find no title
  ///
  /// In en, this message translates to:
  /// **'Nothing found'**
  String get exploreNothingFound;

  /// Explore's wall: the button that opens a well-rated film or series picked at random
  ///
  /// In en, this message translates to:
  /// **'Surprise me'**
  String get exploreSurpriseMe;

  /// Explore: the button on the wall and over the list, and the title of the sheet it opens (order, rating, length, votes, original language)
  ///
  /// In en, this message translates to:
  /// **'More filters'**
  String get exploreMoreFilters;

  /// Explore's More filters sheet: puts its values back as they started; the sentence's words stay
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get exploreClearMoreFilters;

  /// Explore's More filters sheet: the row of the list's order
  ///
  /// In en, this message translates to:
  /// **'Order'**
  String get exploreOrderRow;

  /// Explore's More filters sheet, Order: the value between the arrows
  ///
  /// In en, this message translates to:
  /// **'{order, select, popular{Most popular} topRated{Highest rated} newest{Newest} other{}}'**
  String exploreOrder(String order);

  /// Explore's More filters sheet: the row of the lowest rating out of 10
  ///
  /// In en, this message translates to:
  /// **'Rating at least'**
  String get exploreMinRatingRow;

  /// Explore's More filters sheet: the row of the running time
  ///
  /// In en, this message translates to:
  /// **'Length'**
  String get exploreLengthRow;

  /// Explore's More filters sheet, Length: the value between the arrows; kept short (a phone shows about 14 letters)
  ///
  /// In en, this message translates to:
  /// **'{length, select, under90{Under 90 min} from90To120{90 min – 2 h} over120{Over 2 h} other{Any}}'**
  String exploreLength(String length);

  /// Explore's More filters sheet: the row of the fewest votes a title needs
  ///
  /// In en, this message translates to:
  /// **'Number of votes'**
  String get exploreMinVotesRow;

  /// Explore's More filters sheet: a rating or a number of votes, at least this much (7+, 1,000+)
  ///
  /// In en, this message translates to:
  /// **'{count}+'**
  String exploreAtLeast(int count);

  /// Explore's More filters sheet: the row that opens the list of languages
  ///
  /// In en, this message translates to:
  /// **'Original language'**
  String get exploreLanguageRow;

  /// Explore's More filters sheet: tooltip of the left arrow, which shows the row's previous value
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get explorePreviousValue;

  /// Explore's More filters sheet: tooltip of the right arrow, which shows the row's next value
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get exploreNextValue;

  /// No description provided for @settingsRefreshSources.
  ///
  /// In en, this message translates to:
  /// **'Refresh sources'**
  String get settingsRefreshSources;

  /// No description provided for @settingsRefreshSourcesDesc.
  ///
  /// In en, this message translates to:
  /// **'Fetch the latest source scripts and addresses from the server'**
  String get settingsRefreshSourcesDesc;

  /// No description provided for @settingsSourcesRefreshed.
  ///
  /// In en, this message translates to:
  /// **'Sources refreshed'**
  String get settingsSourcesRefreshed;

  /// No description provided for @introSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip intro'**
  String get introSkip;

  /// No description provided for @introContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get introContinue;

  /// No description provided for @introBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get introBack;

  /// A new user's intro: the last page's button, which closes it and shows Home
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get introStart;

  /// No description provided for @introWelcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome to Cinemuse'**
  String get introWelcomeTitle;

  /// No description provided for @introWelcomeQuestion.
  ///
  /// In en, this message translates to:
  /// **'Which language should the app speak?'**
  String get introWelcomeQuestion;

  /// No description provided for @introWatchTitle.
  ///
  /// In en, this message translates to:
  /// **'How do you like to watch?'**
  String get introWatchTitle;

  /// No description provided for @introAudio.
  ///
  /// In en, this message translates to:
  /// **'Audio'**
  String get introAudio;

  /// No description provided for @introSubtitles.
  ///
  /// In en, this message translates to:
  /// **'Subtitles'**
  String get introSubtitles;

  /// No description provided for @introSubtitlesOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get introSubtitlesOff;

  /// No description provided for @introChangeLater.
  ///
  /// In en, this message translates to:
  /// **'You can change these in Settings.'**
  String get introChangeLater;

  /// No description provided for @introTitlesTitle.
  ///
  /// In en, this message translates to:
  /// **'Pick a few you love'**
  String get introTitlesTitle;

  /// No description provided for @introTitlesDesc.
  ///
  /// In en, this message translates to:
  /// **'They go in your Favorites, and Home suggests more like them.'**
  String get introTitlesDesc;

  /// No description provided for @introSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search for a title you love'**
  String get introSearchHint;

  /// No description provided for @introNotifyTitle.
  ///
  /// In en, this message translates to:
  /// **'Never miss a new episode'**
  String get introNotifyTitle;

  /// No description provided for @introNotifyDesc.
  ///
  /// In en, this message translates to:
  /// **'Get a message on the day something in your agenda comes out, and when there\'s a new version of Cinemuse.'**
  String get introNotifyDesc;

  /// No description provided for @introNotifyTurnOn.
  ///
  /// In en, this message translates to:
  /// **'Turn on notifications'**
  String get introNotifyTurnOn;

  /// No description provided for @introNotifyOn.
  ///
  /// In en, this message translates to:
  /// **'Notifications are on'**
  String get introNotifyOn;

  /// No description provided for @introNotifyNote.
  ///
  /// In en, this message translates to:
  /// **'You can change this in Settings.'**
  String get introNotifyNote;

  /// No description provided for @introBasicsTitle.
  ///
  /// In en, this message translates to:
  /// **'The basics'**
  String get introBasicsTitle;

  /// No description provided for @introFindTitle.
  ///
  /// In en, this message translates to:
  /// **'Find a title'**
  String get introFindTitle;

  /// No description provided for @introFindDesc.
  ///
  /// In en, this message translates to:
  /// **'Search by name, or browse Explore.'**
  String get introFindDesc;

  /// No description provided for @introWatchedTitle.
  ///
  /// In en, this message translates to:
  /// **'Mark it as watched'**
  String get introWatchedTitle;

  /// No description provided for @introWatchedDesc.
  ///
  /// In en, this message translates to:
  /// **'Open a title and press the tick. What you play here is saved by itself.'**
  String get introWatchedDesc;

  /// No description provided for @introNextTitle.
  ///
  /// In en, this message translates to:
  /// **'See what\'s next'**
  String get introNextTitle;

  /// No description provided for @introNextDesc.
  ///
  /// In en, this message translates to:
  /// **'Home keeps your place. New episodes are in Library, under Agenda.'**
  String get introNextDesc;

  /// No description provided for @introMoreTitle.
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get introMoreTitle;

  /// how: remote on a TV, touch on a phone or tablet, anything else with a mouse
  ///
  /// In en, this message translates to:
  /// **'{how, select, remote{Hold OK} touch{Press and hold} other{Right-click}} on a poster, an episode or a list to open a menu with more options, all over the app.'**
  String introMoreDesc(String how);

  /// No description provided for @introRemoteHint.
  ///
  /// In en, this message translates to:
  /// **'On the remote: Up reaches the menu, Back goes back.'**
  String get introRemoteHint;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'it'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'it':
      return AppLocalizationsIt();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
