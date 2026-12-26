import 'package:cinemuse_app/core/utils/app_logger.dart';

/// The longest log the database takes.
const maxReportLogLength = 100000;

// Everything up to the next space, quotes included: an add-on's settings,
// with a debrid key among them, can be written inside its link.
final _link = RegExp(r'([a-zA-Z][a-zA-Z0-9+.-]*):(?:\\?/){2}(\S*)');
final _magnet = RegExp(r'magnet:\S+', caseSensitive: false);
final _afterHost = RegExp(r'''[/\\?#"'<>(),;|{}\[\]]''');

/// The app's log as a report sends it, newest lines kept when it is too
/// long. The log already hides passwords and keys it knows by name; here
/// every link is also cut to its site.
String reportLog(List<LogEntry> entries) {
  final text = cutLinks(entries.join('\n'));
  if (text.length <= maxReportLogLength) return text;
  final tail = text.substring(text.length - maxReportLogLength);
  // The first line is cut in half: leave it out.
  return tail.substring(tail.indexOf('\n') + 1);
}

/// [text] with every link cut to its site: `https://site.com/…`.
String cutLinks(String text) => text
    .replaceAllMapped(_link, (match) {
      final rest = match[2]!;
      final end = rest.indexOf(_afterHost);
      final authority = end < 0 ? rest : rest.substring(0, end);
      // A user name and password can come before the site.
      final host = authority.substring(authority.lastIndexOf('@') + 1);
      return '${match[1]}://$host${end < 0 ? '' : '/…'}';
    })
    .replaceAll(_magnet, 'magnet:…');
