import 'explore_filters.dart';
import 'explore_type.dart';

/// The wall's pictures: one well-known title's wide picture (its TMDB
/// backdrop path) per button, fixed here so the wall never waits for a
/// lookup. The maps' order is the wall's order.
class ExploreWallPictures {
  /// Every film genre.
  static const movieGenres = {
    28: '/gqrnQA6Xppdl8vIb2eJc58VC1tW.jpg', // Mad Max: Fury Road
    35: '/jK65srQczOKTpW62wPxwwKztGgE.jpg', // The Grand Budapest Hotel
    53: '/iWak7wT0j6ycCc8lKr4NBz9c7n5.jpg', // Gone Girl
    27: '/bBQHALHRAaaORlPNXv7fNcRXYdx.jpg', // Get Out
    16: '/g7CHF8gTLGooTbP4GznIGwaqAGL.jpg', // Coco
    878: '/gNdLJU9TxrpGx4dkZidjys3fyy0.jpg', // Blade Runner 2049
    18: '/pNjh59JSxChQktamG3LMp9ZoQzp.jpg', // The Shawshank Redemption
    10749: '/nlPCdZlHtRNcF6C9hzUH4ebmV1w.jpg', // La La Land
    99: '/z2uuQasY4gQJ8VDAFki746JWeQJ.jpg', // Free Solo
    14: '/oiwc338EoBgS4sEI2ixAny4KQKg.jpg', // The Fellowship of the Ring
    80: '/tSPT36ZKlP2WVHJLM4cQPLSzv3b.jpg', // The Godfather
    10751: '/iJgNOTSBNrC90U2xyYq9ln0b35o.jpg', // Paddington 2
    12: '/zPACwR32amTNvzId9qyapCWXYDJ.jpg', // Raiders of the Lost Ark
    9648: '/4HWAQu28e2yaWrtupFPGFkdNU7V.jpg', // Knives Out
    36: '/1m1c5gIWWkb1FEC9lzsoXHhhs7b.jpg', // Braveheart
    10752: '/2lBOQK06tltt8SQaswgb8d657Mv.jpg', // 1917
    37: '/rvRGFevvZK48onX0PYI1eQLbuJd.jpg', // Unforgiven
    10402: '/fRGxZuo7jJUWQsVg9PREb98Aclp.jpg', // Whiplash
    10770: '/2p1nyBVSEBiCTrrZeVSV9nIsqHr.jpg', // High School Musical
  };

  /// Every genre series offer ([ExploreChoices.genreIdsFor]).
  static const seriesGenres = {
    10759: '/9zcbqSxdsRMZWHYtyCd1nXPr2xq.jpg', // The Mandalorian
    16: '/5cvnxEHT3e39DvT6ARw4GNCFrB0.jpg', // Arcane
    35: '/9vMzIrMIncPmtalcxh1MOrgcE6C.jpg', // The Office
    80: '/tsRy63Mu5cu8etL1X7ZLyf7UP1M.jpg', // Breaking Bad
    99: '/1DYpBOVdb7Mzc9DgMCdIBTN1JEC.jpg', // Planet Earth II
    18: '/d87JXX3DLkRJMfm5StCmmnmhHuX.jpg', // Succession
    10751: '/nO7EzksrBzlNpAg5rgv8HzaBIkx.jpg', // Modern Family
    10762: '/tWdNZ3xuFBhJ2ZoQ9vShNGHTb85.jpg', // Bluey
    9648: '/dZklTql88IDOmkC3JAYQSTgyK6f.jpg', // Twin Peaks
    10765: '/9P4IIMYY3HifqeruZq0ZZ9g7YUi.jpg', // Stranger Things
    10766: '/zC6ZiFjYM43d62Ccgw05YVAJlvQ.jpg', // Un posto al sole
    10768: '/2yDV0xLyqW88dn5qE7YCRnoYmfy.jpg', // Band of Brothers
    37: '/ynSOcgDLZfdLCZfRSYZGiTgYJVo.jpg', // Yellowstone
  };

  static const themes = {
    ExploreTheme.superheroes:
        '/cfT29Im5VDvjE0RpyKOSdCKZal7.jpg', // The Dark Knight
    ExploreTheme.heists: '/ncoqdHs1poUaBqyKic9YI8ai7MP.jpg', // Ocean's Eleven
    ExploreTheme.timeTravel:
        '/5bzPWQ2dFUl2aZKkp7ILJVVkRed.jpg', // Back to the Future
    ExploreTheme.trueStories: '/neeNHeXjMF5fXoCJRsOmkNGC7q.jpg', // Oppenheimer
    ExploreTheme.dystopias:
        '/8Y1S9BtmTOh86irwFo7CJ01YPXF.jpg', // Children of Men
    ExploreTheme.comingOfAge: '/yjGllQUm28R4X9xD9T5xMszirgw.jpg', // Stand by Me
    ExploreTheme.roadTrips:
        '/u49EZzHvGCNrHdQxkc3hhLmQEPP.jpg', // Thelma & Louise
    ExploreTheme.serialKillers: '/3zCPI4JFc54xvLaJ71oI2KoP3az.jpg', // Zodiac
    ExploreTheme.space: '/8sNiAPPYU14PUepFNeSNGUTiHW.jpg', // Interstellar
    ExploreTheme.zombies: '/brnfCYyz8EMbBrHgmh8sCwBi5i1.jpg', // Train to Busan
    ExploreTheme.revenge:
        '/iffzIhuLAO38Po6sh1s6ZEVwlNL.jpg', // Kill Bill: Vol. 1
    ExploreTheme.darkComedies: '/TU9NIjwzjoKPwQHoHshkFcQUCG.jpg', // Parasite
  };

  /// [ExploreChoices.countries], each with a film made there.
  static const countries = {
    'IT': '/x4biAVdPVCghBlsVIzB6NmbghIz.jpg', // The Good, the Bad and the Ugly
    'US': '/suaEOtk1N1sgg2MTM7oZd2cfVp3.jpg', // Pulp Fiction
    'GB': '/dkfBKDUIWP1peEszdqK10MkMZCP.jpg', // Trainspotting
    'FR': '/6n53UI4mX9QMfe2S0Pgt8mGebY1.jpg', // Amélie
    'DE': '/wRcm3iwi4BeMN59U4fjO7u3dOVI.jpg', // Run Lola Run
    'ES': '/6G6nqSW9S7EHA9HrYl0Z8uo2H7f.jpg', // Pan's Labyrinth
    'KR': '/rwf5SUTiEsmfkXAgy15R0UtJUtv.jpg', // Oldboy
    'JP': '/m4TUa2ciEWSlk37rOsjiSIvZDXE.jpg', // Spirited Away
    'IN': '/i0Y0wP8H6SRgjr6QmuwbtQbS24D.jpg', // RRR
  };

  /// The genre buttons for [type], with their pictures.
  static Map<int, String> genresFor(ExploreType type) =>
      type == ExploreType.tv ? seriesGenres : movieGenres;
}
