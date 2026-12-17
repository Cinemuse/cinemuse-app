import 'dart:async';
import 'dart:convert';
import 'dart:isolate';

import 'package:cinemuse_app/core/network/network_providers.dart';
import 'package:cinemuse_app/core/network/retry_interceptor.dart';
import 'package:cinemuse_app/features/streaming/remote/hls_manifest_tools.dart';
import 'package:cinemuse_app/features/streaming/remote/kitsu_title_service.dart';
import 'package:cinemuse_app/features/streaming/sources/site_forward.dart';
import 'package:dio/dio.dart';
import 'package:html/parser.dart' as html_parser;
import 'package:js_interpreter/js_interpreter.dart';

/// Executes a remote JavaScript source script (`async function run(ctx, tools)`)
/// inside an isolated background worker with bounded execution time.
class JsScriptRunner {
  static const Duration defaultTimeout = Duration(seconds: 25);
  static const Duration _httpTimeout = Duration(seconds: 15);

  final Dio _dio;
  final KitsuTitleService? _kitsuTitles;
  final Duration _timeout;

  JsScriptRunner({
    required Dio dio,
    KitsuTitleService? kitsuTitles,
    Duration timeout = defaultTimeout,
  }) : _dio = dio,
       _kitsuTitles = kitsuTitles,
       _timeout = timeout;

  /// Runs [script] with input [ctx] and returns its JSON-serializable result.
  ///
  /// Throws [TimeoutException] if the script exceeds [_timeout], or [StateError]
  /// if the script throws or fails to parse.
  Future<Object?> run({
    required String script,
    required Map<String, Object?> ctx,
  }) async {
    final mainPort = ReceivePort();
    final errPort = ReceivePort();
    final exitPort = ReceivePort();
    final isolate = await Isolate.spawn(
      _isolateEntry,
      (mainPort.sendPort, script, ctx),
      onError: errPort.sendPort,
      onExit: exitPort.sendPort,
    );

    final completer = Completer<Object?>();
    final timer = Timer(_timeout, () {
      if (!completer.isCompleted) {
        isolate.kill(priority: Isolate.immediate);
        completer.completeError(
          TimeoutException('Remote script timed out', _timeout),
        );
      }
    });

    final pendingCalls = <Future<void>>[];

    final sub = mainPort.listen((message) {
      if (message is! Map) return;
      final kind = message['type'];
      if (kind == 'done') {
        if (!completer.isCompleted) {
          completer.complete(message['value']);
        }
        return;
      }
      if (kind == 'error') {
        if (!completer.isCompleted) {
          completer.completeError(
            StateError(message['error']?.toString() ?? 'Script failed'),
          );
        }
        return;
      }
      if (kind == 'tool') {
        final replyTo = message['replyTo'] as SendPort;
        final name = message['name'] as String;
        final arg = message['arg'];
        final call = _handleTool(name, arg).then(
          (result) => replyTo.send({'ok': true, 'value': result}),
          onError: (Object e) =>
              replyTo.send({'ok': false, 'error': e.toString()}),
        );
        pendingCalls.add(call);
      }
    });

    final errSub = errPort.listen((err) {
      if (!completer.isCompleted) {
        completer.completeError(StateError('Script isolate failed: $err'));
      }
    });

    final exitSub = exitPort.listen((_) {
      if (!completer.isCompleted) {
        completer.completeError(
          StateError('Script isolate exited without returning a result'),
        );
      }
    });

    try {
      return await completer.future;
    } finally {
      timer.cancel();
      await sub.cancel();
      await errSub.cancel();
      await exitSub.cancel();
      mainPort.close();
      errPort.close();
      exitPort.close();
      isolate.kill(priority: Isolate.immediate);
    }
  }

  Future<Object?> _handleTool(String name, Object? arg) async {
    switch (name) {
      case 'httpGet':
        return _httpRequest('GET', _asMap(arg));
      case 'httpPost':
        return _httpRequest('POST', _asMap(arg));
      case 'trimHls':
        return _trimHls(_asMap(arg));
      case 'kitsuTitles':
        final service = _kitsuTitles;
        if (service == null) return const <String>[];
        return service.fetchTitles(arg?.toString() ?? '');
      default:
        throw UnsupportedError('Unknown script tool: $name');
    }
  }

  Future<Map<String, Object?>> _httpRequest(
    String method,
    Map<String, dynamic> req,
  ) async {
    final url = req['url']?.toString() ?? '';
    if (url.isEmpty) {
      return const {
        'status': 0,
        'text': '',
        'json': null,
        'finalUrl': '',
        'redirectedBase': null,
      };
    }

    final rawHeaders = req['headers'] as Map? ?? const {};
    final headers = <String, dynamic>{
      'User-Agent': browserUserAgent,
      for (final entry in rawHeaders.entries)
        entry.key.toString(): entry.value?.toString() ?? '',
    };
    final opts = req['options'] as Map? ?? const {};
    final skipRetry = opts['skipRetry'] == true;
    final followRedirects = opts['followRedirects'] != false;
    final timeoutMs = opts['timeoutMs'] is int
        ? opts['timeoutMs'] as int
        : _httpTimeout.inMilliseconds;
    final timeout = Duration(milliseconds: timeoutMs.clamp(500, 30000));

    try {
      final response = await _dio.request<String>(
        url,
        data: req['body'],
        options: Options(
          method: method,
          headers: headers,
          responseType: ResponseType.plain,
          followRedirects: followRedirects,
          validateStatus: (_) => true,
          sendTimeout: timeout,
          receiveTimeout: timeout,
          extra: {if (skipRetry) RetryInterceptor.skipRetryKey: true},
        ),
      );

      final text = response.data ?? '';
      Object? parsedJson;
      if (text.isNotEmpty) {
        final trimmed = text.trimLeft();
        if (trimmed.startsWith('{') || trimmed.startsWith('[')) {
          try {
            parsedJson = jsonDecode(text);
          } on FormatException {
            parsedJson = null;
          }
        }
      }

      final startUri = Uri.tryParse(url);
      final origin = startUri != null && startUri.hasAuthority
          ? '${startUri.scheme}://${startUri.authority}'
          : url;
      final forwarded = addressAfterForward(origin, response);
      final finalUri = response.redirects.fold<Uri?>(
        startUri,
        (from, r) => from?.resolveUri(r.location),
      );

      return {
        'status': response.statusCode ?? 0,
        'text': text,
        'json': parsedJson,
        'finalUrl': (finalUri ?? startUri)?.toString() ?? url,
        'redirectedBase': forwarded != origin ? forwarded : null,
      };
    } on DioException catch (e) {
      return {
        'status': e.response?.statusCode ?? 0,
        'text': '',
        'json': null,
        'finalUrl': url,
        'redirectedBase': null,
        'error': e.type.name,
      };
    }
  }

  Future<Map<String, Object?>> _trimHls(Map<String, dynamic> req) async {
    final manifest = req['manifest']?.toString() ?? '';
    final langs = (req['langs'] as List? ?? const [])
        .map((e) => e.toString())
        .toList();
    final cacheKey =
        req['cacheKey']?.toString() ?? manifest.hashCode.toString();

    final trimmed = HlsManifestTools.trimMasterManifest(manifest, langs);
    final filePath = await HlsManifestTools.writeManifestToTempFile(
      trimmed.content,
      cacheKey,
    );

    return {
      'filePath': filePath,
      'audioLanguages': trimmed.audioLanguages,
      'onDemandSubtitles': trimmed.onDemandSubtitles,
    };
  }

  static Map<String, dynamic> _asMap(Object? arg) {
    if (arg is Map) {
      return arg.map((k, v) => MapEntry(k.toString(), v));
    }
    return const {};
  }
}

Future<void> _isolateEntry(
  (SendPort, String, Map<String, Object?>) args,
) async {
  final (parentPort, script, ctx) = args;
  final js = JSInterpreter();

  Object? unwrap(dynamic msg) =>
      msg is List && msg.isNotEmpty ? msg.first : msg;

  Map<String, dynamic> unwrapMap(dynamic msg) {
    final item = unwrap(msg);
    if (item is Map) {
      return item.map((k, v) => MapEntry(k.toString(), v));
    }
    return const {};
  }

  Future<Object?> callHost(String name, Object? arg) async {
    final rp = ReceivePort();
    parentPort.send({
      'type': 'tool',
      'name': name,
      'arg': arg,
      'replyTo': rp.sendPort,
    });
    final response = await rp.first;
    rp.close();
    if (response is Map) {
      if (response['ok'] == true) return response['value'];
      throw StateError(response['error']?.toString() ?? 'Host tool failed');
    }
    return response;
  }

  js.onMessage('httpGet', (dynamic msg) => callHost('httpGet', unwrapMap(msg)));
  js.onMessage(
    'httpPost',
    (dynamic msg) => callHost('httpPost', unwrapMap(msg)),
  );
  js.onMessage('trimHls', (dynamic msg) => callHost('trimHls', unwrapMap(msg)));
  js.onMessage(
    'kitsuTitles',
    (dynamic msg) => callHost('kitsuTitles', unwrap(msg)),
  );

  js.onMessage('htmlAttr', (dynamic msg) {
    final map = unwrapMap(msg);
    final html = map['html']?.toString() ?? '';
    final selector = map['selector']?.toString() ?? '';
    final attr = map['attr']?.toString() ?? '';
    if (selector.isEmpty || attr.isEmpty) return null;
    return html_parser.parse(html).querySelector(selector)?.attributes[attr];
  });

  js.onMessage('htmlText', (dynamic msg) {
    final map = unwrapMap(msg);
    final html = map['html']?.toString() ?? '';
    final selector = map['selector']?.toString() ?? '';
    if (selector.isEmpty) return null;
    return html_parser.parse(html).querySelector(selector)?.text;
  });

  js.onMessage('htmlAll', (dynamic msg) {
    final map = unwrapMap(msg);
    final html = map['html']?.toString() ?? '';
    final selector = map['selector']?.toString() ?? '';
    final attr = map['attr']?.toString();
    if (selector.isEmpty) return const <String>[];
    final elements = html_parser.parse(html).querySelectorAll(selector);
    if (attr != null && attr.isNotEmpty) {
      return elements
          .map((e) => e.attributes[attr])
          .whereType<String>()
          .toList();
    }
    return elements.map((e) => e.text).toList();
  });

  js.onMessage('inspectHls', (dynamic msg) {
    final summary = HlsManifestTools.inspectMasterPlaylist(
      unwrap(msg)?.toString() ?? '',
    );
    return {'languages': summary.languages, 'height': summary.maxHeight};
  });

  js.onMessage('stripSeasonWords', (dynamic msg) {
    final item = unwrap(msg);
    final titles = item is List
        ? item.map((e) => e.toString()).toList()
        : const <String>[];
    return KitsuTitleService.withoutSeasonWords(titles);
  });

  js.onMessage('buildUrl', (dynamic msg) {
    final map = unwrapMap(msg);
    final base = map['base']?.toString() ?? '';
    final rawQuery = map['query'] as Map? ?? const {};
    final uri = Uri.parse(base);
    final query = <String, String>{
      ...uri.queryParameters,
      for (final entry in rawQuery.entries)
        if (entry.value != null) entry.key.toString(): entry.value.toString(),
    };
    return uri
        .replace(queryParameters: query.isEmpty ? null : query)
        .toString();
  });

  const prelude = r'''
const tools = {
  httpGet: (url, headers, options) =>
    sendMessageAsync('httpGet', { url, headers: headers || {}, options: options || {} }),
  httpPost: (url, body, headers, options) =>
    sendMessageAsync('httpPost', { url, body, headers: headers || {}, options: options || {} }),
  htmlAttr: (html, selector, attr) =>
    sendMessage('htmlAttr', { html, selector, attr }),
  htmlText: (html, selector) =>
    sendMessage('htmlText', { html, selector }),
  htmlAll: (html, selector, attr) =>
    sendMessage('htmlAll', { html, selector, attr }),
  trimHls: (manifest, langs, cacheKey) =>
    sendMessageAsync('trimHls', { manifest, langs: langs || [], cacheKey: cacheKey || '' }),
  inspectHls: (manifest) =>
    sendMessage('inspectHls', manifest),
  kitsuTitles: (kitsuId) =>
    sendMessageAsync('kitsuTitles', String(kitsuId)),
  stripSeasonWords: (titles) =>
    sendMessage('stripSeasonWords', titles || []),
  buildUrl: (base, query) =>
    sendMessage('buildUrl', { base, query: query || {} }),
};
''';

  final ctxJson = jsonEncode(ctx);
  final wrapper =
      '''
$prelude
$script
await run($ctxJson, tools);
''';

  try {
    final result = await js.evalAsyncToDart(wrapper);
    parentPort.send({'type': 'done', 'value': result});
  } catch (e) {
    parentPort.send({'type': 'error', 'error': e.toString()});
  } finally {
    js.clearMessageSystem();
  }
}
