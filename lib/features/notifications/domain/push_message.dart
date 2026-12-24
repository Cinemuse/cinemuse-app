/// A notification that arrived while the app was open.
class PushMessage {
  final String title;
  final String body;

  /// The app page it is about, e.g. `/tv/1396`.
  final String path;

  const PushMessage({
    required this.title,
    required this.body,
    required this.path,
  });
}
