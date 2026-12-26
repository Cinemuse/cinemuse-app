/// What a user sends with "Report a problem". Texts longer than the
/// database takes are cut here, so a long one never blocks the report.
class ProblemReport {
  static const maxMessageLength = 4000;
  static const _maxTitleLength = 500;
  static const _maxErrorLength = 2000;
  static const _maxVersionLength = 100;
  static const _maxDeviceLength = 500;

  /// What the user wrote; may be empty when there is an [error].
  final String message;

  /// The title and the words on the player's error screen, when the report
  /// was opened from there.
  final String? title;
  final String? error;
  final String appVersion;
  final String device;

  /// The app's last log lines, already without private links.
  final String log;

  /// The picture's path on the server, when there is one.
  final String? screenshotPath;

  const ProblemReport({
    required this.message,
    this.title,
    this.error,
    required this.appVersion,
    required this.device,
    required this.log,
    this.screenshotPath,
  });

  /// The row, with only the columns the app may write: the server adds the
  /// account and the time.
  Map<String, dynamic> toRow() => {
    'message': _fit(message, maxMessageLength),
    'title': _fit(title, _maxTitleLength),
    'error': _fit(error, _maxErrorLength),
    'app_version': _fit(appVersion, _maxVersionLength),
    'device': _fit(device, _maxDeviceLength),
    'log': _fit(log, null),
    'screenshot': screenshotPath,
  };

  static String? _fit(String? text, int? maxLength) {
    if (text == null) return null;
    // Postgres refuses the null character.
    final clean = text.replaceAll('\u0000', '');
    if (maxLength == null) return clean;
    // By whole characters: a cut through an emoji isn't valid text.
    return String.fromCharCodes(clean.runes.take(maxLength));
  }
}
