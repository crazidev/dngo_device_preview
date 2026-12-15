import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'js_network_probe.dart';
import 'network_format.dart';

/// Serves the previewed page from 127.0.0.1 so the injected script can replace
/// `fetch` and the other browser network APIs, then posts each call back here.
class NetworkProxy {
  NetworkProxy({required this.onProbe, required this.onExchange});

  final void Function(JsNetworkReport report) onProbe;
  final void Function(JsNetworkReport exchange) onExchange;

  HttpServer? _server;
  HttpClient? _client;
  Uri? _upstream;
  int _seq = 0;

  bool get isRunning => _server != null;
  int get port => _server?.port ?? 0;

  Future<void> start() async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.idleTimeout = const Duration(minutes: 30);
    final client = HttpClient();
    client.userAgent = null;
    client.connectionTimeout = const Duration(seconds: 15);
    client.idleTimeout = const Duration(minutes: 5);
    _server = server;
    _client = client;
    server.listen(_handle, onError: (_) {});
  }

  Future<void> close() async {
    final server = _server;
    final client = _client;
    _server = null;
    _client = null;
    client?.close(force: true);
    await server?.close(force: true);
  }

  bool isOwn(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null || _server == null) return false;
    return uri.host == '127.0.0.1' && uri.port == port;
  }

  /// The address the web view should open for a page the user typed.
  String wrap(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null || !isRunning) return url;
    if (isOwn(url)) return url;
    if (uri.scheme != 'http' && uri.scheme != 'https') return url;
    _upstream = Uri(
      scheme: uri.scheme,
      host: uri.host,
      port: uri.hasPort ? uri.port : null,
    );
    return Uri(
      scheme: 'http',
      host: '127.0.0.1',
      port: port,
      path: uri.path.isEmpty ? '/' : uri.path,
      query: uri.hasQuery ? uri.query : null,
    ).toString();
  }

  /// The page URL to show in the address bar.
  String logicalUrl(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null || !isOwn(url)) return url;
    final cross = crossOriginTarget(uri);
    if (cross != null) return cross.toString();
    final upstream = _upstream;
    if (upstream == null) return url;
    return joinUpstream(upstream, uri).toString();
  }

  Future<void> _handle(HttpRequest request) async {
    try {
      final path = request.uri.path;
      if (path == '/__dn/log') {
        await _handleLocal(request);
        return;
      }
      await _forward(request);
    } catch (error) {
      try {
        request.response.statusCode = 502;
        request.response.headers
            .set('content-type', 'text/plain; charset=utf-8');
        request.response.write('Preview proxy failed: $error');
        await request.response.close();
      } catch (_) {}
    }
  }

  Future<void> _handleLocal(HttpRequest request) async {
    if (request.uri.path == '/__dn/log') {
      final bytes = await _readAll(request, 400000);
      final report =
          parseJsNetworkReport(utf8.decode(bytes, allowMalformed: true));
      if (report != null) onProbe(report);
      request.response.statusCode = 204;
      request.response.headers.set('access-control-allow-origin', '*');
      await request.response.close();
    }
  }

  Future<void> _forward(HttpRequest request) async {
    final cross = crossOriginTarget(request.uri);
    final upstream = _upstream;
    final target = cross ??
        (upstream == null ? null : joinUpstream(upstream, request.uri));
    if (target == null) {
      request.response.statusCode = 404;
      await request.response.close();
      return;
    }
    final probed = isProbeMarked(
      request.uri,
      probeHeader: request.headers.value('x-dn-probe'),
    );
    final bytes = await _readAll(request, 2000000);
    final client = _client;
    if (client == null) return;
    final upstreamRequest = await client.openUrl(request.method, target);
    upstreamRequest.followRedirects = false;
    _copyRequestHeaders(request.headers, upstreamRequest.headers, target);
    if (bytes.isNotEmpty) upstreamRequest.add(bytes);
    final started = DateTime.now();
    _seq = _seq + 1;
    final id = 'px-$_seq';
    final incoming = await upstreamRequest.close();
    final mime = incoming.headers.value('content-type') ?? '';
    final mainFrame = !probed &&
        request.method.toUpperCase() == 'GET' &&
        (request.headers.value('accept') ?? '').contains('text/html') &&
        (mime.contains('html') || mime.isEmpty);
    if (mainFrame) {
      _upstream = Uri(
        scheme: target.scheme,
        host: target.host,
        port: target.hasPort ? target.port : null,
      );
    }
    final buffer = _shouldBuffer(mime, incoming.contentLength);
    if (!buffer) {
      _writeResponseHeaders(request.response, incoming, target);
      if (!probed) {
        _reportExchange(
          id: id,
          request: request,
          target: target,
          status: incoming.statusCode,
          statusText: incoming.reasonPhrase,
          mime: mime,
          requestBody: _textSample(bytes),
          responseBody: null,
          responseHeaders: _headerMap(incoming.headers),
          started: started,
          isMainFrame: mainFrame,
          bodyOmitted: true,
          sizeBytes: incoming.contentLength < 0 ? null : incoming.contentLength,
        );
      }
      incoming.listen(
        request.response.add,
        onDone: () {
          request.response.close();
        },
        onError: (_, __) {
          request.response.close();
        },
        cancelOnError: true,
      );
      return;
    }
    final responseBytes = await _readAll(incoming, 6000000);
    var outgoing = responseBytes;
    final html = utf8.decode(responseBytes, allowMalformed: true);
    if (_shouldInject(mime, html)) {
      final script = networkProbeScript(upstreamOrigin: target.origin);
      outgoing = utf8.encode(injectNetworkProbe(html, script));
    }
    _writeResponseHeaders(request.response, incoming, target);
    request.response.contentLength = outgoing.length;
    request.response.add(outgoing);
    await request.response.close();
    if (probed) return;
    final stored = mime.contains('html') ? responseBytes : outgoing;
    _reportExchange(
      id: id,
      request: request,
      target: target,
      status: incoming.statusCode,
      statusText: incoming.reasonPhrase,
      mime: mime,
      requestBody: _textSample(bytes),
      responseBody: _textSample(stored),
      responseHeaders: _headerMap(incoming.headers),
      started: started,
      isMainFrame: mainFrame,
      bodyOmitted: _omitBody(mime),
      sizeBytes: responseBytes.length,
    );
  }

  void _reportExchange({
    required String id,
    required HttpRequest request,
    required Uri target,
    required int status,
    required String statusText,
    required String mime,
    required String? requestBody,
    required String? responseBody,
    required Map<String, String> responseHeaders,
    required DateTime started,
    required bool isMainFrame,
    required bool bodyOmitted,
    required int? sizeBytes,
  }) {
    onExchange(
      JsNetworkReport(
        id: id,
        phase: 'end',
        kind: isMainFrame ? 'document' : 'resource',
        url: target.toString(),
        method: request.method.toUpperCase(),
        requestHeaders: _headerMap(request.headers),
        responseHeaders: responseHeaders,
        requestBody: requestBody,
        responseBody: bodyOmitted ? null : responseBody,
        status: status,
        statusText: statusText,
        mime: mime,
        durationMs: DateTime.now().difference(started).inMilliseconds,
        bodyOmitted: bodyOmitted,
        isMainFrame: isMainFrame,
        initiator: isMainFrame ? 'Navigation' : 'Parser',
      ),
    );
  }

  bool _shouldBuffer(String mime, int length) {
    final lower = mime.toLowerCase();
    if (lower.contains('event-stream')) return false;
    if (lower.startsWith('video/') || lower.startsWith('audio/')) return false;
    if (length > 6000000) return false;
    return true;
  }

  bool _shouldInject(String mime, String body) {
    final lower = mime.toLowerCase();
    if (lower.contains('html')) return true;
    if (lower.contains('javascript') ||
        lower.contains('css') ||
        lower.contains('json') ||
        lower.contains('image/')) {
      return false;
    }
    final start = body.trimLeft().toLowerCase();
    return start.startsWith('<!doctype html') ||
        start.startsWith('<html') ||
        start.startsWith('<head');
  }

  bool _omitBody(String mime) {
    final lower = mime.toLowerCase();
    if (lower.startsWith('image/') ||
        lower.startsWith('font/') ||
        lower.startsWith('video/') ||
        lower.startsWith('audio/')) {
      return true;
    }
    return false;
  }

  void _copyRequestHeaders(HttpHeaders from, HttpHeaders to, Uri target) {
    final origin = _originOf(target);
    from.forEach((name, values) {
      final lower = name.toLowerCase();
      if (_dropRequestHeader(lower)) return;
      if (lower == 'origin') {
        to.set('origin', origin);
        return;
      }
      if (lower == 'referer') {
        final parsed = Uri.tryParse(values.first);
        final upstream = _upstream;
        if (parsed != null &&
            parsed.host == '127.0.0.1' &&
            parsed.port == port &&
            upstream != null) {
          final real =
              crossOriginTarget(parsed) ?? joinUpstream(upstream, parsed);
          to.set('referer', real.toString());
        } else {
          to.set('referer', values.join(', '));
        }
        return;
      }
      to.set(name, values.join(', '));
    });
  }

  void _writeResponseHeaders(
    HttpResponse response,
    HttpClientResponse upstream,
    Uri target,
  ) {
    response.statusCode = upstream.statusCode;
    response.reasonPhrase = upstream.reasonPhrase;
    upstream.headers.forEach((name, values) {
      final lower = name.toLowerCase();
      if (_dropResponseHeader(lower)) return;
      if (lower == 'location' && values.isNotEmpty) {
        response.headers.set(
          'location',
          rewriteProxyLocation(
            location: values.first,
            base: target,
            upstream: _upstream ?? target,
            port: port,
          ),
        );
        return;
      }
      if (lower == 'set-cookie') {
        for (final value in values) {
          response.headers.add('set-cookie', rewriteSetCookie(value));
        }
        return;
      }
      response.headers.set(name, values.join(', '));
    });
  }

  bool _dropRequestHeader(String lower) {
    return lower == 'host' ||
        lower == 'content-length' ||
        lower == 'accept-encoding' ||
        lower == 'connection' ||
        lower == 'keep-alive' ||
        lower == 'proxy-authenticate' ||
        lower == 'proxy-authorization' ||
        lower == 'te' ||
        lower == 'trailer' ||
        lower == 'transfer-encoding' ||
        lower == 'upgrade' ||
        lower == 'x-dn-probe';
  }

  bool _dropResponseHeader(String lower) {
    return lower == 'content-length' ||
        lower == 'content-encoding' ||
        lower == 'transfer-encoding' ||
        lower == 'connection' ||
        lower == 'keep-alive';
  }

  Map<String, String> _headerMap(HttpHeaders headers) {
    final out = <String, String>{};
    headers.forEach((name, values) {
      final lower = name.toLowerCase();
      if (lower == 'x-dn-probe') return;
      out[lower] = values.join(', ');
    });
    return out;
  }

  String? _textSample(List<int> bytes) {
    if (bytes.isEmpty) return null;
    final text = utf8.decode(bytes, allowMalformed: true);
    if (_looksBinary(text)) return null;
    if (text.length <= kMaxStoredBodyChars) return text;
    return text.substring(0, kMaxStoredBodyChars);
  }

  bool _looksBinary(String text) {
    final sample = text.length < 80 ? text : text.substring(0, 80);
    for (final unit in sample.codeUnits) {
      if (unit == 0) return true;
    }
    return false;
  }

  String _originOf(Uri target) {
    final port = target.hasPort ? ':${target.port}' : '';
    final implied = (target.scheme == 'https' && target.port == 443) ||
        (target.scheme == 'http' && target.port == 80);
    if (!target.hasPort || implied) {
      return '${target.scheme}://${target.host}';
    }
    return '${target.scheme}://${target.host}$port';
  }

  Future<List<int>> _readAll(Stream<List<int>> stream, int cap) {
    final completer = Completer<List<int>>();
    final bytes = <int>[];
    stream.listen(
      (chunk) {
        if (bytes.length >= cap) return;
        final room = cap - bytes.length;
        if (chunk.length <= room) {
          bytes.addAll(chunk);
        } else {
          bytes.addAll(chunk.take(room));
        }
      },
      onDone: () {
        if (!completer.isCompleted) completer.complete(bytes);
      },
      onError: (Object error, StackTrace stack) {
        if (!completer.isCompleted) completer.completeError(error, stack);
      },
      cancelOnError: true,
    );
    return completer.future;
  }
}
