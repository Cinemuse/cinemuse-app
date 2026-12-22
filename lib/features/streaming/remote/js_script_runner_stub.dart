import 'package:cinemuse_app/features/streaming/remote/kitsu_title_service.dart';
import 'package:dio/dio.dart';

/// Web stub: remote JS source scripts run only on native platforms.
class JsScriptRunner {
  static const Duration defaultTimeout = Duration(seconds: 25);

  JsScriptRunner({
    required Dio dio,
    KitsuTitleService? kitsuTitles,
    Duration timeout = defaultTimeout,
  });

  Future<Object?> run({
    required String script,
    required Map<String, Object?> ctx,
  }) => Future.error(
    UnsupportedError('Remote JS scripts are not supported on Web'),
  );
}
