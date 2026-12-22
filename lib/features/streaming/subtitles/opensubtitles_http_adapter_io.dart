import 'dart:io';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';

void configureOpenSubtitlesUserAgent(Dio dio, String userAgent) {
  // Set User-Agent at the transport level so dart:io doesn't override it.
  (dio.httpClientAdapter as IOHttpClientAdapter).createHttpClient = () {
    final client = HttpClient();
    client.userAgent = userAgent;
    return client;
  };
}
