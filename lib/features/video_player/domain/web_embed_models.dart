/// Builds the privacy-enhanced YouTube embed URL for trailer playback on Web.
Uri? buildYouTubeEmbedUrl(String queryId) {
  final trimmedId = queryId.trim();
  if (trimmedId.isEmpty) return null;
  return Uri.https('www.youtube-nocookie.com', '/embed/$trimmedId', const {
    'autoplay': '1',
    'rel': '0',
  });
}
