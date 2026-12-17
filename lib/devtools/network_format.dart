import 'dart:convert';

/// Chrome DevTools resource categories shown in the Network filter bar.
enum NetworkKind { doc, fetch, js, css, img, font, media, other }

/// Lifecycle of one row in the network log.
enum NetworkPhase { pending, complete, failed }

/// One captured exchange, shaped like a Chrome Network row plus its detail.
class NetworkLogEntry {
  const NetworkLogEntry({
    required this.id,
    required this.url,
    required this.method,
    required this.kind,
    required this.isMainFrame,
    required this.phase,
    required this.startedAt,
    required this.query,
    required this.requestHeaders,
    required this.responseHeaders,
    this.statusCode,
    this.statusText,
    this.mimeType,
    this.requestBody,
    this.responseBody,
    this.bodyTruncated = false,
    this.bodyOmitted = false,
    this.sizeBytes,
    this.durationMs,
    this.pageLoadMs,
    this.error,
    this.initiator = 'Navigation',
  });

  final String id;
  final String url;
  final String method;
  final NetworkKind kind;
  final bool isMainFrame;
  final NetworkPhase phase;
  final DateTime startedAt;
  final Map<String, String> query;
  final Map<String, String> requestHeaders;
  final Map<String, String> responseHeaders;
  final int? statusCode;
  final String? statusText;
  final String? mimeType;
  final String? requestBody;
  final String? responseBody;
  final bool bodyTruncated;
  final bool bodyOmitted;
  final int? sizeBytes;
  final int? durationMs;
  final int? pageLoadMs;
  final String? error;
  final String initiator;

  Uri? get uri => Uri.tryParse(url);

  String get name {
    final parsed = uri;
    if (parsed == null) return url;
    if (parsed.pathSegments.isEmpty ||
        (parsed.pathSegments.length == 1 &&
            parsed.pathSegments.first.isEmpty)) {
      return parsed.host.isEmpty ? url : parsed.host;
    }
    final last = parsed.pathSegments.last;
    if (last.isEmpty) return parsed.host;
    return last;
  }

  String get host => uri?.host ?? '';

  String get kindLabel => switch (kind) {
        NetworkKind.doc => 'Doc',
        NetworkKind.fetch => 'Fetch',
        NetworkKind.js => 'JS',
        NetworkKind.css => 'CSS',
        NetworkKind.img => 'Img',
        NetworkKind.font => 'Font',
        NetworkKind.media => 'Media',
        NetworkKind.other => 'Other',
      };

  bool get isJsonBody =>
      !bodyOmitted &&
      responseBody != null &&
      looksLikeJson(responseBody!, mimeType);

  bool get isJsonRequest =>
      requestBody != null &&
      requestBody!.trim().isNotEmpty &&
      looksLikeJson(requestBody!, null);

  NetworkLogEntry copyWith({
    String? method,
    NetworkKind? kind,
    NetworkPhase? phase,
    int? statusCode,
    String? statusText,
    String? mimeType,
    Map<String, String>? requestHeaders,
    Map<String, String>? responseHeaders,
    String? requestBody,
    String? responseBody,
    bool? bodyTruncated,
    bool? bodyOmitted,
    int? sizeBytes,
    int? durationMs,
    int? pageLoadMs,
    String? error,
    String? initiator,
  }) {
    return NetworkLogEntry(
      id: id,
      url: url,
      method: method ?? this.method,
      kind: kind ?? this.kind,
      isMainFrame: isMainFrame,
      phase: phase ?? this.phase,
      startedAt: startedAt,
      query: query,
      requestHeaders: requestHeaders ?? this.requestHeaders,
      responseHeaders: responseHeaders ?? this.responseHeaders,
      statusCode: statusCode ?? this.statusCode,
      statusText: statusText ?? this.statusText,
      mimeType: mimeType ?? this.mimeType,
      requestBody: requestBody ?? this.requestBody,
      responseBody: responseBody ?? this.responseBody,
      bodyTruncated: bodyTruncated ?? this.bodyTruncated,
      bodyOmitted: bodyOmitted ?? this.bodyOmitted,
      sizeBytes: sizeBytes ?? this.sizeBytes,
      durationMs: durationMs ?? this.durationMs,
      pageLoadMs: pageLoadMs ?? this.pageLoadMs,
      error: error ?? this.error,
      initiator: initiator ?? this.initiator,
    );
  }
}

/// How a token in a formatted JSON document should be colored.
enum JsonTone { plain, key, string, number, keyword }

class JsonToken {
  const JsonToken(this.text, this.tone);

  final String text;
  final JsonTone tone;
}

const int kMaxStoredBodyChars = 160000;
const int kMaxColoredBodyChars = 24000;

NetworkKind kindFromUrl(String url, {String? mime, bool isDocument = false}) {
  if (isDocument) return NetworkKind.doc;
  final mimeLower = (mime ?? '').toLowerCase();
  final path = (Uri.tryParse(url)?.path ?? url).toLowerCase();
  if (mimeLower.contains('javascript') ||
      path.endsWith('.js') ||
      path.endsWith('.mjs') ||
      path.endsWith('.cjs')) {
    return NetworkKind.js;
  }
  if (mimeLower.contains('css') || path.endsWith('.css'))
    return NetworkKind.css;
  if (mimeLower.startsWith('font/') ||
      mimeLower.contains('font') ||
      path.endsWith('.woff') ||
      path.endsWith('.woff2') ||
      path.endsWith('.ttf') ||
      path.endsWith('.otf') ||
      path.endsWith('.eot')) {
    return NetworkKind.font;
  }
  if (mimeLower.startsWith('image/') ||
      path.endsWith('.png') ||
      path.endsWith('.jpg') ||
      path.endsWith('.jpeg') ||
      path.endsWith('.gif') ||
      path.endsWith('.webp') ||
      path.endsWith('.svg') ||
      path.endsWith('.ico') ||
      path.endsWith('.avif')) {
    return NetworkKind.img;
  }
  if (mimeLower.startsWith('video/') ||
      mimeLower.startsWith('audio/') ||
      path.endsWith('.mp4') ||
      path.endsWith('.webm') ||
      path.endsWith('.mp3')) {
    return NetworkKind.media;
  }
  if (mimeLower.contains('json') ||
      path.endsWith('.json') ||
      path.contains('/api/') ||
      path.contains('/graphql')) {
    return NetworkKind.fetch;
  }
  return NetworkKind.other;
}

bool prefersHeadRequest(String url) {
  final kind = kindFromUrl(url);
  return kind == NetworkKind.img ||
      kind == NetworkKind.font ||
      kind == NetworkKind.media;
}

bool isBinaryMime(String? mime) {
  final m = (mime ?? '').toLowerCase();
  return m.startsWith('image/') ||
      m.startsWith('font/') ||
      m.startsWith('video/') ||
      m.startsWith('audio/') ||
      m.contains('octet-stream') ||
      m.contains('font');
}

bool looksLikeJson(String raw, String? mime) {
  final m = (mime ?? '').toLowerCase();
  if (m.contains('html') || m.contains('javascript') || m.contains('css')) {
    return m.contains('json');
  }
  if (m.contains('json')) return true;
  final trimmed = raw.trimLeft();
  return trimmed.startsWith('{') || trimmed.startsWith('[');
}

/// Pretty-prints [raw] when it is JSON. Returns the original text otherwise.
String formatBody(String raw, {String? mime}) {
  if (!looksLikeJson(raw, mime)) return raw;
  try {
    final decoded = jsonDecode(raw);
    return const JsonEncoder.withIndent('  ').convert(decoded);
  } catch (_) {
    return raw;
  }
}

/// Splits formatted JSON into colored tokens. Keys, strings, numbers, and
/// literals each get their own tone, matching Chrome's pretty-print colors.
List<JsonToken> colorizeJson(String source) {
  final tokens = <JsonToken>[];
  var i = 0;
  while (i < source.length) {
    final ch = source.codeUnitAt(i);
    if (ch == 0x22) {
      final end = _scanString(source, i);
      final text = source.substring(i, end);
      final tone = _isJsonKey(source, end) ? JsonTone.key : JsonTone.string;
      tokens.add(JsonToken(text, tone));
      i = end;
      continue;
    }
    if (_isNumberStart(source, i)) {
      final end = _scanNumber(source, i);
      tokens.add(JsonToken(source.substring(i, end), JsonTone.number));
      i = end;
      continue;
    }
    if (_isIdentStart(ch)) {
      final end = _scanIdent(source, i);
      final text = source.substring(i, end);
      final tone = (text == 'true' || text == 'false' || text == 'null')
          ? JsonTone.keyword
          : JsonTone.plain;
      tokens.add(JsonToken(text, tone));
      i = end;
      continue;
    }
    final start = i;
    i++;
    while (i < source.length) {
      final next = source.codeUnitAt(i);
      if (next == 0x22 || _isNumberStart(source, i) || _isIdentStart(next)) {
        break;
      }
      i++;
    }
    tokens.add(JsonToken(source.substring(start, i), JsonTone.plain));
  }
  return tokens;
}

String formatBytes(int? bytes) {
  if (bytes == null || bytes < 0) return '—';
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) {
    final kb = bytes / 1024;
    return '${kb >= 10 ? kb.toStringAsFixed(0) : kb.toStringAsFixed(1)} kB';
  }
  final mb = bytes / (1024 * 1024);
  return '${mb >= 10 ? mb.toStringAsFixed(0) : mb.toStringAsFixed(1)} MB';
}

String formatDuration(int? ms) {
  if (ms == null) return '';
  if (ms < 1000) return '$ms ms';
  return '${(ms / 1000).toStringAsFixed(2)} s';
}

String statusLabel(NetworkLogEntry entry) {
  if (entry.phase == NetworkPhase.pending) return '…';
  if (entry.statusCode != null) return '${entry.statusCode}';
  return 'ERR';
}

/// A request declared by a page or by a script it loads.
class ScriptRequest {
  const ScriptRequest(this.url, {this.method = 'GET'});

  final String url;
  final String method;
}

/// True when a main-frame navigation should replace the log.
///
/// Redirects and the web view's second callback for the same load arrive
/// before the document has finished. Those keep the log, so script and fetch
/// rows discovered from the HTML are not wiped. A later navigation to a
/// different document replaces it, matching Chrome with preserve-log off.
bool shouldReplaceNetworkLog({
  required bool preserveLog,
  required bool isMainFrame,
  required bool pageSettled,
  required bool sameDocument,
}) {
  if (preserveLog || !isMainFrame || !pageSettled || sameDocument) {
    return false;
  }
  return true;
}

/// Same document, ignoring the query string Next.js uses for RSC payloads.
bool sameDocumentUrl(String a, String b) {
  final left = Uri.tryParse(a);
  final right = Uri.tryParse(b);
  if (left == null || right == null) return a == b;
  return left.scheme == right.scheme &&
      left.host == right.host &&
      left.port == right.port &&
      _normalizedPath(left) == _normalizedPath(right);
}

String _normalizedPath(Uri uri) {
  final path = uri.path;
  if (path.length > 1 && path.endsWith('/')) {
    return path.substring(0, path.length - 1);
  }
  return path.isEmpty ? '/' : path;
}

/// Pulls stylesheet, script, image, preload, and declared fetch URLs out of
/// an HTML document.
///
/// Styles and scripts are returned first so the log fills the way Chrome's
/// parser-initiated requests do, then images and fetch URLs, capped at [limit].
List<String> extractResourceUrls(String html, Uri base, {int limit = 100}) {
  final tagRe = RegExp(
    '<(script|img|source|iframe|video|audio|link|embed)\\b([^>]*)>',
    caseSensitive: false,
  );
  final found = <_FoundUrl>[];
  final seen = <String>{};
  void add(String? raw, int priority) {
    if (raw == null || raw.isEmpty || raw.contains(r'${')) return;
    if (raw.endsWith('/') && raw.contains('.')) {
      raw = raw.substring(0, raw.length - 1);
    }
    final abs = resolveResourceUrl(raw, base);
    if (abs == null || !_worthRequesting(abs)) return;
    final url = abs.toString();
    if (!seen.add(url)) return;
    found.add(_FoundUrl(url, priority));
  }

  for (final match in tagRe.allMatches(html)) {
    final tag = (match.group(1) ?? '').toLowerCase();
    final attrs = _attributes(match.group(2) ?? '');
    final raw = tag == 'link' ? attrs['href'] : attrs['src'];
    if (raw == null || raw.isEmpty) continue;
    if (tag == 'link' && !_linkWorthLogging(attrs['rel'], attrs['as'])) {
      continue;
    }
    add(raw, _priority(tag, attrs['rel'], attrs['as']));
    if (found.length > limit * 3) break;
  }
  for (final match in _embeddedUrlPattern.allMatches(html)) {
    final raw = match.group(1);
    if (raw == null) continue;
    add(raw, raw.contains('/api/') ? 1 : _priorityFromPath(raw));
    if (found.length > limit * 4) break;
  }
  found.sort((a, b) => a.priority.compareTo(b.priority));
  return found.take(limit).map((e) => e.url).toList();
}

/// `fetch("...")` targets in a script, including the method when it is written
/// next to the call.
List<ScriptRequest> extractScriptRequests(
  String source,
  Uri base, {
  int limit = 40,
}) {
  final found = <ScriptRequest>[];
  final seen = <String>{};
  for (final match in _fetchCallPattern.allMatches(source)) {
    final raw = match.group(1);
    if (raw == null || raw.isEmpty || raw.contains(r'${')) continue;
    final abs = resolveResourceUrl(raw, base);
    if (abs == null || !_worthRequesting(abs)) continue;
    final url = abs.toString();
    if (!seen.add(url)) continue;
    final tail = (match.group(2) ?? '').toLowerCase();
    final method = tail.contains('post')
        ? 'POST'
        : tail.contains('put')
            ? 'PUT'
            : tail.contains('patch')
                ? 'PATCH'
                : tail.contains('delete')
                    ? 'DELETE'
                    : 'GET';
    found.add(ScriptRequest(url, method: method));
    if (found.length >= limit) break;
  }
  return found;
}

final RegExp _embeddedUrlPattern = RegExp(
  '''['"]((?:https?:)?//[^'"\\s<>\\\\]+|/(?:_next|api|icons|svgs|assets)/[^'"\\s<>\\\\]+)['"]''',
  caseSensitive: false,
);

final RegExp _fetchCallPattern = RegExp(
  '''fetch\\(\\s*['"]([^'"\\s]+)['"]([^)]{0,120})''',
  caseSensitive: false,
);

Uri? resolveResourceUrl(String raw, Uri base) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return null;
  final lower = trimmed.toLowerCase();
  if (lower.startsWith('data:') ||
      lower.startsWith('blob:') ||
      lower.startsWith('javascript:') ||
      lower.startsWith('about:') ||
      lower.startsWith('#')) {
    return null;
  }
  final withScheme =
      trimmed.startsWith('//') ? '${base.scheme}:$trimmed' : trimmed;
  final parsed = Uri.tryParse(withScheme);
  if (parsed == null) return null;
  final abs = parsed.hasScheme ? parsed : base.resolveUri(parsed);
  if (abs.scheme != 'http' && abs.scheme != 'https') return null;
  return abs;
}

class _FoundUrl {
  const _FoundUrl(this.url, this.priority);
  final String url;
  final int priority;
}

int _priority(String tag, String? rel, String? asType) {
  final relLower = (rel ?? '').toLowerCase();
  final asLower = (asType ?? '').toLowerCase();
  if (tag == 'script' ||
      relLower.contains('stylesheet') ||
      asLower == 'script' ||
      asLower == 'style') {
    return 0;
  }
  if (asLower == 'font' || tag == 'link') return 1;
  if (tag == 'img' || tag == 'source' || asLower == 'image') return 2;
  return 3;
}

int _priorityFromPath(String raw) {
  final path = raw.toLowerCase();
  if (path.contains('.js') || path.contains('.css') || path.contains('.mjs')) {
    return 0;
  }
  if (path.contains('.woff') || path.contains('.ttf')) return 1;
  if (path.contains('.png') ||
      path.contains('.svg') ||
      path.contains('.jpg') ||
      path.contains('.webp') ||
      path.contains('.ico')) {
    return 2;
  }
  return 1;
}

bool _worthRequesting(Uri uri) {
  if (uri.host.isEmpty) return true;
  final host = uri.host.toLowerCase();
  if (host == 'www.w3.org' || host.endsWith('.w3.org')) return false;
  if (host == 'react.dev' ||
      host.endsWith('.react.dev') ||
      host.endsWith('nextjs.org') ||
      host == 'base-ui.com') {
    return false;
  }
  return true;
}

bool _linkWorthLogging(String? rel, String? asType) {
  final relLower = (rel ?? '').toLowerCase();
  final asLower = (asType ?? '').toLowerCase();
  if (relLower.contains('stylesheet') ||
      relLower.contains('modulepreload') ||
      relLower.contains('preload') ||
      relLower.contains('prefetch') ||
      relLower.contains('icon')) {
    return true;
  }
  return asLower == 'script' ||
      asLower == 'style' ||
      asLower == 'font' ||
      asLower == 'image';
}

Map<String, String> _attributes(String source) {
  final attrRe = RegExp(
    '''([\\w:-]+)\\s*=\\s*(?:"([^"]*)"|'([^']*)'|([^\\s"'>]+))''',
    caseSensitive: false,
  );
  final attrs = <String, String>{};
  for (final match in attrRe.allMatches(source)) {
    final name = (match.group(1) ?? '').toLowerCase();
    final value = match.group(2) ?? match.group(3) ?? match.group(4) ?? '';
    attrs[name] = value;
  }
  return attrs;
}

int _scanString(String source, int start) {
  var i = start + 1;
  while (i < source.length) {
    final ch = source.codeUnitAt(i);
    if (ch == 0x5C) {
      i += i + 1 < source.length ? 2 : 1;
      continue;
    }
    if (ch == 0x22) return i + 1;
    i++;
  }
  return source.length;
}

bool _isJsonKey(String source, int afterString) {
  var i = afterString;
  while (i < source.length) {
    final ch = source.codeUnitAt(i);
    if (ch == 0x20 || ch == 0x09 || ch == 0x0A || ch == 0x0D) {
      i++;
      continue;
    }
    return ch == 0x3A;
  }
  return false;
}

bool _isNumberStart(String source, int i) {
  final ch = source.codeUnitAt(i);
  if (ch >= 0x30 && ch <= 0x39) return true;
  if (ch != 0x2D || i + 1 >= source.length) return false;
  final next = source.codeUnitAt(i + 1);
  return next >= 0x30 && next <= 0x39;
}

int _scanNumber(String source, int start) {
  var i = start + 1;
  while (i < source.length) {
    final ch = source.codeUnitAt(i);
    final ok = (ch >= 0x30 && ch <= 0x39) ||
        ch == 0x2E ||
        ch == 0x65 ||
        ch == 0x45 ||
        ch == 0x2B ||
        ch == 0x2D;
    if (!ok) break;
    i++;
  }
  return i;
}

bool _isIdentStart(int ch) =>
    (ch >= 0x41 && ch <= 0x5A) || (ch >= 0x61 && ch <= 0x7A);

int _scanIdent(String source, int start) {
  var i = start + 1;
  while (i < source.length && _isIdentStart(source.codeUnitAt(i))) {
    i++;
  }
  return i;
}
