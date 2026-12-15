import 'dart:convert';

import 'package:dio/dio.dart';

import '../device_preview/device_preview_state.dart';
import 'js_network_probe.dart';
import 'network_format.dart';
import 'network_proxy.dart';

/// Captures the exchanges a previewed page triggers.
///
/// The web view only reports document navigations. [startCapture] opens a
/// localhost proxy, the page is loaded through it, and an injected script
/// replaces `fetch`, `XMLHttpRequest`, `EventSource`, `sendBeacon`, and
/// `WebSocket`. Each call posts back to the proxy, which records the real
/// method, headers, and body. Tag loads are recorded by the proxy itself.
/// If the proxy cannot bind, document navigations are still replayed with Dio.
class NetworkMonitor {
  NetworkMonitor(this.controller);

  NetworkProxy? _proxy;

  final DevicePreviewController controller;

  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 18),
      followRedirects: false,
      responseType: ResponseType.plain,
      validateStatus: (code) => code != null && code < 600,
      headers: const {
        'User-Agent': 'Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) '
            'AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 '
            'Mobile/15E148 Safari/604.1',
        'Accept-Language': 'en-US,en;q=0.9',
      },
    ),
  );

  int _seq = 0;
  DateTime? _mainFrameStartedAt;
  String? _mainFrameUrl;
  bool _pageSettled = false;
  final Map<String, DateTime> _seenAt = {};

  /// Opens the localhost proxy that installs the JavaScript network probe.
  Future<void> startCapture() async {
    if (_proxy != null) return;
    final proxy =
        NetworkProxy(onProbe: _ingestProbe, onExchange: _ingestExchange);
    try {
      await proxy.start();
    } catch (_) {
      await proxy.close();
      return;
    }
    _proxy = proxy;
  }

  Future<void> closeCapture() async {
    final proxy = _proxy;
    _proxy = null;
    await proxy?.close();
  }

  bool captures(String url) => _proxy?.isOwn(url) ?? false;

  /// Address-bar URL for a web-view callback that may be a proxy address.
  String logicalUrl(String url) => _proxy?.logicalUrl(url) ?? url;

  /// URL the web view should load so the probe can see later requests.
  String captureUrl(String url) => _proxy?.wrap(url) ?? url;

  /// Drops the log for a navigation the user started (address bar or reload).
  ///
  /// Redirects that the web view reports on their own must not come through
  /// here, or the script and fetch rows for the page just loaded disappear.
  void prepareForUserNavigation() {
    _pageSettled = false;
    _mainFrameUrl = null;
    _seenAt.clear();
    if (!controller.networkPreserveLog.value) {
      controller.clearNetworkLogs();
    }
  }

  /// Page-start events arrive alongside [recordNavigation]. Ignore the twin
  /// callback, and still log when the web view only reports the page start.
  void recordPageStart(String url) {
    if (_recentMainFrame(url, const Duration(milliseconds: 500))) return;
    recordNavigation(url, isMainFrame: true);
  }

  void recordNavigation(String url, {required bool isMainFrame}) {
    if (captures(url)) return;
    if (!controller.networkRecording.value) return;
    final uri = Uri.tryParse(url);
    if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https')) {
      return;
    }
    final same = _mainFrameUrl != null && sameDocumentUrl(url, _mainFrameUrl!);
    if (shouldReplaceNetworkLog(
      preserveLog: controller.networkPreserveLog.value,
      isMainFrame: isMainFrame,
      pageSettled: _pageSettled,
      sameDocument: same,
    )) {
      _pageSettled = false;
      _mainFrameUrl = null;
      _seenAt.clear();
      controller.clearNetworkLogs();
    }
    if (_seenRecently(url)) return;
    final epoch = controller.networkEpoch.value;

    final entry = NetworkLogEntry(
      id: 'net-${_seq++}',
      url: uri.toString(),
      method: 'GET',
      kind: kindFromUrl(uri.toString(), isDocument: isMainFrame),
      isMainFrame: isMainFrame,
      phase: NetworkPhase.pending,
      startedAt: DateTime.now(),
      query: _queryOf(uri),
      requestHeaders: const {},
      responseHeaders: const {},
      initiator: isMainFrame ? 'Navigation' : 'Other',
    );
    if (isMainFrame) {
      _mainFrameStartedAt = entry.startedAt;
      _mainFrameUrl = entry.url;
    }
    _seenAt[entry.url] = entry.startedAt;
    controller.upsertNetworkLog(entry);
    _capture(
      entry,
      epoch,
      discover: isMainFrame,
      head: prefersHeadRequest(entry.url),
      hops: 0,
    );
  }

  bool _seenRecently(String url) {
    final at = _seenAt[url];
    if (at == null) return false;
    return DateTime.now().difference(at) < const Duration(seconds: 4);
  }

  bool _recentMainFrame(String url, Duration window) {
    final logs = controller.networkLogs.value;
    final now = DateTime.now();
    for (var i = logs.length - 1; i >= 0; i--) {
      final entry = logs[i];
      if (!entry.isMainFrame || entry.url != url) continue;
      return now.difference(entry.startedAt) <= window;
    }
    return false;
  }

  void notePageFinished(String url) {
    _pageSettled = true;
    final started = _mainFrameStartedAt;
    if (started == null) return;
    final ms = DateTime.now().difference(started).inMilliseconds;
    final logs = controller.networkLogs.value;
    for (var i = logs.length - 1; i >= 0; i--) {
      final entry = logs[i];
      if (!entry.isMainFrame) continue;
      if (url.isNotEmpty && entry.url != url && entry.url != _mainFrameUrl) {
        continue;
      }
      controller.upsertNetworkLog(entry.copyWith(pageLoadMs: ms));
      return;
    }
  }

  Future<void> _capture(
    NetworkLogEntry entry,
    int generation, {
    required bool discover,
    required bool head,
    required int hops,
    bool scanScripts = false,
  }) async {
    final started = DateTime.now();
    try {
      final response = await _send(entry, head);
      if (generation != controller.networkEpoch.value) return;
      final code = response.statusCode ?? 0;
      if (head && (code == 405 || code == 501)) {
        await _capture(
          entry,
          generation,
          discover: discover,
          head: false,
          hops: hops,
          scanScripts: scanScripts,
        );
        return;
      }
      final updated = _fromResponse(entry, response, started);
      if (generation != controller.networkEpoch.value) return;
      controller.upsertNetworkLog(updated);
      if (_isRedirect(code) && hops < 5) {
        final location = response.headers.value('location');
        if (location != null && location.isNotEmpty) {
          _followRedirect(entry, location, generation, hops + 1);
        }
        return;
      }
      final body = updated.responseBody;
      if (body == null || body.isEmpty) return;
      final mime = updated.mimeType ?? '';
      if (discover &&
          (mime.contains('html') ||
              body.trimLeft().startsWith('<') ||
              body.contains('<script') ||
              body.contains('<link'))) {
        await _discoverResources(body, entry.url, generation);
      } else if (scanScripts &&
          kindFromUrl(updated.url, mime: mime) == NetworkKind.js) {
        await _discoverScriptRequests(body, entry.url, generation);
      }
    } on DioException catch (error) {
      if (generation != controller.networkEpoch.value) return;
      final response = error.response;
      if (response != null) {
        controller.upsertNetworkLog(_fromResponse(entry, response, started));
        return;
      }
      controller.upsertNetworkLog(
        entry.copyWith(
          phase: NetworkPhase.failed,
          durationMs: DateTime.now().difference(started).inMilliseconds,
          error: error.message ?? 'Failed to load',
        ),
      );
    } catch (error) {
      if (generation != controller.networkEpoch.value) return;
      controller.upsertNetworkLog(
        entry.copyWith(
          phase: NetworkPhase.failed,
          durationMs: DateTime.now().difference(started).inMilliseconds,
          error: '$error',
        ),
      );
    }
  }

  void _followRedirect(
    NetworkLogEntry from,
    String location,
    int generation,
    int hops,
  ) {
    final base = Uri.tryParse(from.url);
    if (base == null) return;
    final next = resolveResourceUrl(location, base);
    if (next == null) return;
    final entry = NetworkLogEntry(
      id: 'net-${_seq++}',
      url: next.toString(),
      method: 'GET',
      kind: from.isMainFrame ? NetworkKind.doc : kindFromUrl(next.toString()),
      isMainFrame: from.isMainFrame,
      phase: NetworkPhase.pending,
      startedAt: DateTime.now(),
      query: _queryOf(next),
      requestHeaders: const {},
      responseHeaders: const {},
      initiator: 'Redirect',
    );
    if (from.isMainFrame) _mainFrameUrl = entry.url;
    _seenAt[entry.url] = entry.startedAt;
    controller.upsertNetworkLog(entry);
    _capture(
      entry,
      generation,
      discover: from.isMainFrame,
      head: prefersHeadRequest(entry.url),
      hops: hops,
    );
  }

  Future<void> _discoverResources(
    String html,
    String pageUrl,
    int generation,
  ) async {
    final base = Uri.tryParse(pageUrl);
    if (base == null || generation != controller.networkEpoch.value) return;
    final methods = <String, String>{};
    final initiators = <String, String>{};
    for (final request in extractScriptRequests(html, base)) {
      methods[request.url] = request.method;
      initiators[request.url] = 'Script';
    }
    for (final url in extractResourceUrls(html, base)) {
      methods.putIfAbsent(
        url,
        () => prefersHeadRequest(url) ? 'HEAD' : 'GET',
      );
      initiators.putIfAbsent(url, () => 'Parser');
    }
    final jobs = <Future<void> Function()>[];
    for (final url in methods.keys) {
      if (url == pageUrl || _seenRecently(url)) continue;
      final uri = Uri.tryParse(url);
      if (uri == null) continue;
      final method = methods[url] ?? 'GET';
      final entry = _childEntry(
        url,
        uri,
        method: method,
        initiator: initiators[url] ?? 'Parser',
        requestBody: _writesBody(method) ? '{}' : null,
      );
      jobs.add(
        () => _capture(
          entry,
          generation,
          discover: false,
          head: method == 'HEAD',
          hops: 0,
          scanScripts: kindFromUrl(url) == NetworkKind.js,
        ),
      );
    }
    await _runPool(jobs, 4);
  }

  Future<void> _discoverScriptRequests(
    String source,
    String pageUrl,
    int generation,
  ) async {
    final base = Uri.tryParse(pageUrl);
    if (base == null || generation != controller.networkEpoch.value) return;
    final jobs = <Future<void> Function()>[];
    for (final request in extractScriptRequests(source, base)) {
      if (request.url == pageUrl || _seenRecently(request.url)) continue;
      final uri = Uri.tryParse(request.url);
      if (uri == null) continue;
      final entry = _childEntry(
        request.url,
        uri,
        method: request.method,
        initiator: 'Script',
        requestBody: _writesBody(request.method) ? '{}' : null,
      );
      jobs.add(
        () => _capture(
          entry,
          generation,
          discover: false,
          head: false,
          hops: 0,
        ),
      );
      if (jobs.length >= 40) break;
    }
    await _runPool(jobs, 4);
  }

  NetworkLogEntry _childEntry(
    String url,
    Uri uri, {
    required String method,
    required String initiator,
    String? requestBody,
  }) {
    final now = DateTime.now();
    _seenAt[url] = now;
    final entry = NetworkLogEntry(
      id: 'net-${_seq++}',
      url: url,
      method: method,
      kind: kindFromUrl(url),
      isMainFrame: false,
      phase: NetworkPhase.pending,
      startedAt: now,
      query: _queryOf(uri),
      requestHeaders: const {},
      responseHeaders: const {},
      requestBody: requestBody,
      initiator: initiator,
    );
    controller.upsertNetworkLog(entry);
    return entry;
  }

  bool _writesBody(String method) {
    final upper = method.toUpperCase();
    return upper == 'POST' || upper == 'PUT' || upper == 'PATCH';
  }

  Future<Response<dynamic>> _send(NetworkLogEntry entry, bool head) {
    final options = _acceptFor(entry);
    if (head || entry.method.toUpperCase() == 'HEAD') {
      return _dio.head<dynamic>(entry.url, options: options);
    }
    if (_writesBody(entry.method)) {
      return _dio.request<dynamic>(
        entry.url,
        data: entry.requestBody ?? '{}',
        options: options.copyWith(
          method: entry.method.toUpperCase(),
          contentType: 'application/json',
        ),
      );
    }
    return _dio.get<dynamic>(entry.url, options: options);
  }

  NetworkLogEntry _fromResponse(
    NetworkLogEntry entry,
    Response<dynamic> response,
    DateTime started,
  ) {
    final headers = _flatten(response.headers);
    final mime = headers['content-type'];
    final requestHeaders = <String, String>{};
    response.requestOptions.headers.forEach((key, value) {
      if (value != null) requestHeaders[key.toString()] = value.toString();
    });
    final omitBody = isBinaryMime(mime) || prefersHeadRequest(entry.url);
    String? body;
    var truncated = false;
    if (!omitBody && response.data != null) {
      final raw = _asText(response.data);
      if (raw.length > kMaxStoredBodyChars) {
        body = raw.substring(0, kMaxStoredBodyChars);
        truncated = true;
      } else {
        body = raw;
      }
    }
    final lengthHeader = int.tryParse(headers['content-length'] ?? '');
    final size = lengthHeader ?? (body == null ? null : body.length);
    final code = response.statusCode;
    return entry.copyWith(
      method: response.requestOptions.method,
      kind: entry.isMainFrame
          ? NetworkKind.doc
          : kindFromUrl(entry.url, mime: mime),
      phase: code == null ? NetworkPhase.failed : NetworkPhase.complete,
      statusCode: code,
      statusText: response.statusMessage,
      mimeType: mime,
      requestHeaders: requestHeaders,
      responseHeaders: headers,
      responseBody: body,
      bodyTruncated: truncated,
      bodyOmitted: omitBody,
      sizeBytes: size,
      durationMs: DateTime.now().difference(started).inMilliseconds,
    );
  }

  String _asText(Object? data) {
    if (data is String) return data;
    if (data == null) return '';
    try {
      return jsonEncode(data);
    } catch (_) {
      return data.toString();
    }
  }

  Options _acceptFor(NetworkLogEntry entry) {
    final accept = entry.isMainFrame
        ? 'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8'
        : '*/*';
    return Options(
      headers: {'Accept': accept},
      responseType: ResponseType.plain,
      followRedirects: false,
      validateStatus: (code) => code != null && code < 600,
    );
  }

  Map<String, String> _flatten(Headers headers) {
    final out = <String, String>{};
    headers.map.forEach((key, values) {
      out[key] = values.join(', ');
    });
    return out;
  }

  Map<String, String> _queryOf(Uri uri) {
    final out = <String, String>{};
    uri.queryParameters.forEach((key, value) {
      out[key] = value;
    });
    return out;
  }

  void _ingestProbe(JsNetworkReport report) => _ingest(report, fromProbe: true);

  void _ingestExchange(JsNetworkReport report) =>
      _ingest(report, fromProbe: false);

  void _ingest(JsNetworkReport report, {required bool fromProbe}) {
    if (!controller.networkRecording.value) return;
    final uri = Uri.tryParse(report.url);
    if (uri == null) return;
    final scheme = uri.scheme;
    if (scheme != 'http' &&
        scheme != 'https' &&
        scheme != 'ws' &&
        scheme != 'wss') {
      return;
    }
    if (!fromProbe && report.isMainFrame) {
      final same =
          _mainFrameUrl != null && sameDocumentUrl(report.url, _mainFrameUrl!);
      if (shouldReplaceNetworkLog(
        preserveLog: controller.networkPreserveLog.value,
        isMainFrame: true,
        pageSettled: _pageSettled,
        sameDocument: same,
      )) {
        _pageSettled = false;
        _mainFrameUrl = null;
        _seenAt.clear();
        controller.clearNetworkLogs();
      }
      _mainFrameStartedAt = DateTime.now();
      _mainFrameUrl = report.url;
    }
    final logs = controller.networkLogs.value;
    NetworkLogEntry? existing;
    for (final entry in logs) {
      if (entry.id == report.id) {
        existing = entry;
        break;
      }
    }
    final phase = report.networkPhase;
    final entry = NetworkLogEntry(
      id: report.id,
      url: report.url,
      method: report.method,
      kind: report.networkKind,
      isMainFrame: report.isMainFrame,
      phase: phase,
      startedAt: existing?.startedAt ?? DateTime.now(),
      query: _queryOf(uri),
      requestHeaders: report.requestHeaders.isEmpty
          ? (existing?.requestHeaders ?? const {})
          : report.requestHeaders,
      responseHeaders: report.responseHeaders.isEmpty
          ? (existing?.responseHeaders ?? const {})
          : report.responseHeaders,
      statusCode: report.status == 0 ? existing?.statusCode : report.status,
      statusText: report.statusText ?? existing?.statusText,
      mimeType: report.mime ?? existing?.mimeType,
      requestBody: report.requestBody ?? existing?.requestBody,
      responseBody: report.bodyOmitted
          ? null
          : (report.responseBody ?? existing?.responseBody),
      bodyTruncated: report.bodyTruncated || (existing?.bodyTruncated ?? false),
      bodyOmitted: report.bodyOmitted,
      sizeBytes: report.responseBody?.length ?? existing?.sizeBytes,
      durationMs: report.durationMs ?? existing?.durationMs,
      pageLoadMs: existing?.pageLoadMs,
      error: report.error ?? existing?.error,
      initiator: report.initiator,
    );
    controller.upsertNetworkLog(entry);
  }

  bool _isRedirect(int code) => code >= 300 && code < 400;

  Future<void> _runPool(List<Future<void> Function()> jobs, int width) async {
    if (jobs.isEmpty) return;
    var cursor = 0;
    Future<void> worker() async {
      while (true) {
        final index = cursor;
        cursor++;
        if (index >= jobs.length) return;
        await jobs[index]();
      }
    }

    final runners = <Future<void>>[];
    final count = width < jobs.length ? width : jobs.length;
    for (var i = 0; i < count; i++) {
      runners.add(worker());
    }
    await Future.wait(runners);
  }
}
