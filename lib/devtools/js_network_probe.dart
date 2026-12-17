import 'dart:convert';

import 'network_format.dart';

/// Browser APIs that move bytes for a page.
///
/// Qanoroo (and Next) call `fetch`, including `fetch(computedUrl)`, and open
/// `EventSource` for live runs. Other sites still use `XMLHttpRequest`,
/// `navigator.sendBeacon`, and `WebSocket`. Tag loads (scripts, styles,
/// images, fonts) are not JavaScript calls; the local proxy records those
/// because the document is served from the proxy origin.
const List<String> kJavaScriptNetworkApis = [
  'fetch',
  'XMLHttpRequest',
  'EventSource',
  'sendBeacon',
  'WebSocket',
];

/// One report from the injected script, or one exchange the proxy itself saw.
class JsNetworkReport {
  const JsNetworkReport({
    required this.id,
    required this.phase,
    required this.kind,
    required this.url,
    required this.method,
    required this.requestHeaders,
    required this.responseHeaders,
    this.requestBody,
    this.responseBody,
    this.status,
    this.statusText,
    this.mime,
    this.durationMs,
    this.error,
    this.bodyOmitted = false,
    this.bodyTruncated = false,
    this.isMainFrame = false,
    this.initiator = 'Fetch',
  });

  final String id;
  final String phase;
  final String kind;
  final String url;
  final String method;
  final Map<String, String> requestHeaders;
  final Map<String, String> responseHeaders;
  final String? requestBody;
  final String? responseBody;
  final int? status;
  final String? statusText;
  final String? mime;
  final int? durationMs;
  final String? error;
  final bool bodyOmitted;
  final bool bodyTruncated;
  final bool isMainFrame;
  final String initiator;

  NetworkKind get networkKind {
    if (isMainFrame) return NetworkKind.doc;
    if (kind == 'websocket') return NetworkKind.other;
    if (kind == 'fetch' ||
        kind == 'xhr' ||
        kind == 'beacon' ||
        kind == 'eventsource') {
      return NetworkKind.fetch;
    }
    return kindFromUrl(url, mime: mime);
  }

  NetworkPhase get networkPhase {
    if (phase == 'start') return NetworkPhase.pending;
    if (phase == 'error') return NetworkPhase.failed;
    return NetworkPhase.complete;
  }
}

/// Path prefix for a fetch whose host is not the page the proxy is serving.
const String kCrossOriginPrefix = '/__dn/x/';

/// The page URL a root-relative proxy request stands for.
Uri joinUpstream(Uri upstream, Uri request) {
  final params = Map<String, String>.from(request.queryParameters);
  params.remove('__dnprobe');
  return Uri(
    scheme: upstream.scheme,
    host: upstream.host,
    port: upstream.hasPort ? upstream.port : null,
    path: request.path.isEmpty ? '/' : request.path,
    queryParameters: params.isEmpty ? null : params,
  );
}

/// A `/__dn/x/https/host/path` request, or null when [request] is same-origin.
Uri? crossOriginTarget(Uri request) {
  if (!request.path.startsWith(kCrossOriginPrefix)) return null;
  final encoded = request.path.substring(kCrossOriginPrefix.length);
  final slash = encoded.indexOf('/');
  if (slash <= 0) return null;
  final scheme = encoded.substring(0, slash);
  if (scheme != 'http' && scheme != 'https') return null;
  final after = encoded.substring(slash + 1);
  final pathAt = after.indexOf('/');
  final hostPort = pathAt < 0 ? after : after.substring(0, pathAt);
  if (hostPort.isEmpty) return null;
  final colon = hostPort.lastIndexOf(':');
  final portText = colon >= 0 ? hostPort.substring(colon + 1) : '';
  final parsedPort = int.tryParse(portText);
  final host = parsedPort == null ? hostPort : hostPort.substring(0, colon);
  final port = parsedPort;
  if (host.isEmpty) return null;
  final path = pathAt < 0 ? '/' : after.substring(pathAt);
  final params = Map<String, String>.from(request.queryParameters);
  params.remove('__dnprobe');
  return Uri(
    scheme: scheme,
    host: host,
    port: port,
    path: path.isEmpty ? '/' : path,
    queryParameters: params.isEmpty ? null : params,
  );
}

/// Where the web view should go next so it stays on the proxy.
String rewriteProxyLocation({
  required String location,
  required Uri base,
  required Uri upstream,
  required int port,
}) {
  final resolved = base.resolve(location);
  if (resolved.scheme != 'http' && resolved.scheme != 'https') return location;
  final same = _sameOrigin(resolved, upstream) || _sameOrigin(resolved, base);
  if (same) {
    return Uri(
      scheme: 'http',
      host: '127.0.0.1',
      port: port,
      path: resolved.path.isEmpty ? '/' : resolved.path,
      query: resolved.hasQuery ? resolved.query : null,
    ).toString();
  }
  return Uri(
    scheme: 'http',
    host: '127.0.0.1',
    port: port,
    path:
        '$kCrossOriginPrefix${resolved.scheme}/${_hostPort(resolved)}${resolved.path.isEmpty ? '/' : resolved.path}',
    query: resolved.hasQuery ? resolved.query : null,
  ).toString();
}

bool _sameOrigin(Uri a, Uri b) {
  if (a.scheme != b.scheme || a.host != b.host) return false;
  return _explicitPort(a) == _explicitPort(b);
}

int? _explicitPort(Uri uri) {
  if (!uri.hasPort) return _defaultPort(uri.scheme);
  return uri.port;
}

bool isProbeMarked(Uri request, {String? probeHeader}) {
  if (probeHeader == '1') return true;
  return request.queryParameters['__dnprobe'] == '1';
}

/// Inline script that replaces the page's network APIs and posts each call.
String networkProbeScript({required String upstreamOrigin}) {
  return '''
(function () {
  var UPSTREAM = ${jsonEncode(upstreamOrigin)};
  var REPORT = location.origin + "/__dn/log";
  var origFetch = window.fetch ? window.fetch.bind(window) : null;
  var seq = 1;
  function under(abs, origin) {
    if (abs === origin) return true;
    if (abs.indexOf(origin) !== 0) return false;
    var next = abs.charAt(origin.length);
    return next === "/" || next === "?" || next === "#" || next === "";
  }
  function logical(url) {
    try {
      var abs = new URL(String(url), location.href).href;
      var cross = location.origin + "/__dn/x/";
      if (abs.indexOf(cross) === 0) {
        var rest = abs.slice(cross.length);
        var cut = rest.indexOf("/");
        var scheme = cut < 0 ? rest : rest.slice(0, cut);
        var after = cut < 0 ? "" : rest.slice(cut + 1);
        var pathAt = after.indexOf("/");
        var qAt = after.indexOf("?");
        var hashAt = after.indexOf("#");
        var hostEnd = after.length;
        if (pathAt >= 0 && pathAt < hostEnd) hostEnd = pathAt;
        if (qAt >= 0 && qAt < hostEnd) hostEnd = qAt;
        if (hashAt >= 0 && hashAt < hostEnd) hostEnd = hashAt;
        var host = after.slice(0, hostEnd);
        var tail = after.slice(hostEnd);
        if (tail === "") tail = "/";
        else if (tail.charAt(0) !== "/" && tail.charAt(0) !== "?" && tail.charAt(0) !== "#") tail = "/" + tail;
        return scheme + "://" + host + tail;
      }
      if (under(abs, location.origin)) return UPSTREAM + abs.slice(location.origin.length);
      return abs;
    } catch (e) {
      return String(url);
    }
  }
  function proxied(url) {
    var abs = logical(url);
    try {
      if (abs.indexOf(REPORT) === 0) return abs;
      if (under(abs, UPSTREAM)) return location.origin + abs.slice(UPSTREAM.length);
      var u = new URL(abs);
      if (u.protocol !== "http:" && u.protocol !== "https:") return abs;
      return location.origin + "/__dn/x/" + u.protocol.replace(":", "") + "/" + u.host + u.pathname + u.search + u.hash;
    } catch (e) {
      return abs;
    }
  }
  function send(entry) {
    if (!origFetch) return;
    try {
      origFetch(REPORT, {
        method: "POST",
        headers: {"Content-Type": "application/json"},
        body: JSON.stringify(entry),
        credentials: "omit",
        keepalive: true
      });
    } catch (e) {}
  }
  function headersOf(h) {
    var out = {};
    try {
      if (!h) return out;
      if (typeof Headers !== "undefined" && h instanceof Headers) {
        h.forEach(function (v, k) { out[String(k)] = String(v); });
      } else if (Object.prototype.toString.call(h) === "[object Array]") {
        for (var i = 0; i < h.length; i++) out[String(h[i][0])] = String(h[i][1]);
      } else {
        for (var k in h) if (Object.prototype.hasOwnProperty.call(h, k)) out[k] = String(h[k]);
      }
    } catch (e) {}
    return out;
  }
  function bodyText(body) {
    try {
      if (body == null) return null;
      if (typeof body === "string") return body.slice(0, $kMaxStoredBodyChars);
      if (typeof URLSearchParams !== "undefined" && body instanceof URLSearchParams) {
        return body.toString().slice(0, $kMaxStoredBodyChars);
      }
    } catch (e) {}
    return null;
  }
  function nextId() {
    var id = "js-" + seq;
    seq = seq + 1;
    return id;
  }
  if (origFetch) {
    window.fetch = function (input, init) {
      var raw = (typeof input === "string" || input instanceof URL) ? String(input) : (input && input.url) || "";
      if (String(raw).indexOf(REPORT) === 0) return origFetch(input, init);
      var id = nextId();
      var method = (init && init.method) || (input && input.method) || "GET";
      var url = logical(raw);
      var reqHeaders = headersOf(init && init.headers);
      if (input && input.headers) {
        var fromReq = headersOf(input.headers);
        for (var key in fromReq) reqHeaders[key] = fromReq[key];
      }
      var reqBody = bodyText(init && init.body);
      var started = Date.now();
      send({id: id, phase: "start", kind: "fetch", url: url, method: method, requestHeaders: reqHeaders, requestBody: reqBody});
      var next = proxied(url);
      var headers = new Headers((init && init.headers) || (input && input.headers) || {});
      headers.set("x-dn-probe", "1");
      var nextInit = {
        method: method,
        headers: headers,
        body: (method === "GET" || method === "HEAD") ? undefined : ((init && init.body != null) ? init.body : (input && input.body)),
        credentials: (init && init.credentials) || (input && input.credentials) || "same-origin",
        cache: (init && init.cache) || (input && input.cache),
        redirect: (init && init.redirect) || (input && input.redirect),
        referrer: (init && init.referrer) || (input && input.referrer),
        integrity: (init && init.integrity) || (input && input.integrity),
        keepalive: init ? init.keepalive : undefined,
        signal: (init && init.signal) || (input && input.signal),
        mode: "same-origin"
      };
      return origFetch(next, nextInit).then(function (res) {
        var copy = res.clone();
        var resHeaders = {};
        try { res.headers.forEach(function (v, k) { resHeaders[k] = v; }); } catch (e) {}
        copy.text().then(function (text) {
          send({id: id, phase: "end", kind: "fetch", url: url, method: method, status: res.status, statusText: res.statusText, mime: res.headers.get("content-type"), responseHeaders: resHeaders, responseBody: String(text).slice(0, $kMaxStoredBodyChars), durationMs: Date.now() - started});
        }, function () {
          send({id: id, phase: "end", kind: "fetch", url: url, method: method, status: res.status, statusText: res.statusText, responseHeaders: resHeaders, durationMs: Date.now() - started, bodyOmitted: true});
        });
        return res;
      }, function (err) {
        send({id: id, phase: "error", kind: "fetch", url: url, method: method, error: String(err && err.message || err), durationMs: Date.now() - started});
        throw err;
      });
    };
  }
  var XHR = window.XMLHttpRequest;
  if (XHR) {
    var open = XHR.prototype.open;
    var sendXhr = XHR.prototype.send;
    var setHeader = XHR.prototype.setRequestHeader;
    XHR.prototype.open = function (method, url) {
      this.__dn = {method: String(method || "GET"), url: logical(url), headers: {}};
      var args = Array.prototype.slice.call(arguments);
      args[1] = proxied(this.__dn.url);
      return open.apply(this, args);
    };
    XHR.prototype.setRequestHeader = function (name, value) {
      if (this.__dn) this.__dn.headers[String(name)] = String(value);
      return setHeader.apply(this, arguments);
    };
    XHR.prototype.send = function (body) {
      var meta = this.__dn || {method: "GET", url: logical(""), headers: {}};
      var id = nextId();
      var self = this;
      var started = Date.now();
      try { setHeader.call(this, "x-dn-probe", "1"); } catch (e) {}
      send({id: id, phase: "start", kind: "xhr", url: meta.url, method: meta.method, requestHeaders: meta.headers, requestBody: bodyText(body)});
      this.addEventListener("loadend", function () {
        var failed = !self.status;
        send({id: id, phase: failed ? "error" : "end", kind: "xhr", url: meta.url, method: meta.method, status: self.status, statusText: self.statusText, mime: self.getResponseHeader("content-type"), responseBody: typeof self.responseText === "string" ? self.responseText.slice(0, $kMaxStoredBodyChars) : null, durationMs: Date.now() - started, error: failed ? "XMLHttpRequest failed" : null});
      });
      return sendXhr.apply(this, arguments);
    };
  }
  if (navigator.sendBeacon) {
    var beacon = navigator.sendBeacon.bind(navigator);
    navigator.sendBeacon = function (url, data) {
      var logicalUrl = logical(url);
      var id = nextId();
      var target = proxied(logicalUrl);
      target += (target.indexOf("?") >= 0 ? "&" : "?") + "__dnprobe=1";
      send({id: id, phase: "end", kind: "beacon", url: logicalUrl, method: "POST", requestBody: bodyText(data)});
      return beacon(target, data);
    };
  }
  var ES = window.EventSource;
  if (ES) {
    var WrappedES = function (url, opts) {
      var logicalUrl = logical(url);
      var id = nextId();
      var target = proxied(logicalUrl);
      target += (target.indexOf("?") >= 0 ? "&" : "?") + "__dnprobe=1";
      send({id: id, phase: "start", kind: "eventsource", url: logicalUrl, method: "GET"});
      var es = opts === undefined ? new ES(target) : new ES(target, opts);
      es.addEventListener("open", function () {
        send({id: id, phase: "end", kind: "eventsource", url: logicalUrl, method: "GET", status: 200, mime: "text/event-stream"});
      });
      es.addEventListener("error", function () {
        send({id: id, phase: "error", kind: "eventsource", url: logicalUrl, method: "GET", error: "EventSource error"});
      });
      return es;
    };
    WrappedES.prototype = ES.prototype;
    WrappedES.CONNECTING = ES.CONNECTING;
    WrappedES.OPEN = ES.OPEN;
    WrappedES.CLOSED = ES.CLOSED;
    window.EventSource = WrappedES;
  }
  var WS = window.WebSocket;
  if (WS) {
    var WrappedWS = function (url, protocols) {
      var id = nextId();
      var raw = String(url);
      send({id: id, phase: "start", kind: "websocket", url: raw, method: "GET"});
      var ws = protocols === undefined ? new WS(url) : new WS(url, protocols);
      ws.addEventListener("open", function () {
        send({id: id, phase: "end", kind: "websocket", url: raw, method: "GET", status: 101});
      });
      ws.addEventListener("error", function () {
        send({id: id, phase: "error", kind: "websocket", url: raw, method: "GET", error: "WebSocket error"});
      });
      return ws;
    };
    WrappedWS.prototype = WS.prototype;
    WrappedWS.CONNECTING = WS.CONNECTING;
    WrappedWS.OPEN = WS.OPEN;
    WrappedWS.CLOSING = WS.CLOSING;
    WrappedWS.CLOSED = WS.CLOSED;
    window.WebSocket = WrappedWS;
  }
})();
''';
}

/// Inserts the probe as the first script in [html].
String injectNetworkProbe(String html, String script) {
  final tag = '<script>$script</script>';
  final head = RegExp('<head\\b[^>]*>', caseSensitive: false);
  final match = head.firstMatch(html);
  if (match != null) {
    return html.replaceRange(match.end, match.end, tag);
  }
  return '$tag$html';
}

/// Drops attributes that would not stick on the proxy's http origin.
String rewriteSetCookie(String value) {
  final kept = <String>[];
  var sawSameSite = false;
  for (final part in value.split(';')) {
    final trimmed = part.trim();
    if (trimmed.isEmpty) continue;
    final lower = trimmed.toLowerCase();
    if (lower.startsWith('domain=')) continue;
    if (lower == 'secure') continue;
    if (lower.startsWith('samesite=')) {
      kept.add('SameSite=Lax');
      sawSameSite = true;
      continue;
    }
    kept.add(trimmed);
  }
  if (!sawSameSite) kept.add('SameSite=Lax');
  return kept.join('; ');
}

/// Parses a callback body. Returns null when it is not a network report.
JsNetworkReport? parseJsNetworkReport(String body) {
  Object? decoded;
  try {
    decoded = jsonDecode(body);
  } catch (_) {
    return null;
  }
  if (decoded is! Map) return null;
  final id = decoded['id'];
  final url = decoded['url'];
  if (id is! String || id.isEmpty || url is! String || url.isEmpty) {
    return null;
  }
  final kind = decoded['kind'] is String ? decoded['kind'] as String : 'fetch';
  return JsNetworkReport(
    id: id,
    phase: decoded['phase'] is String ? decoded['phase'] as String : 'end',
    kind: kind,
    url: url,
    method: decoded['method'] is String
        ? (decoded['method'] as String).toUpperCase()
        : 'GET',
    requestHeaders: _stringMap(decoded['requestHeaders']),
    responseHeaders: _stringMap(decoded['responseHeaders']),
    requestBody: _clip(decoded['requestBody']),
    responseBody: _clip(decoded['responseBody']),
    status:
        decoded['status'] is num ? (decoded['status'] as num).toInt() : null,
    statusText: decoded['statusText'] is String
        ? decoded['statusText'] as String
        : null,
    mime: decoded['mime'] is String ? decoded['mime'] as String : null,
    durationMs: decoded['durationMs'] is num
        ? (decoded['durationMs'] as num).toInt()
        : null,
    error: decoded['error'] is String ? decoded['error'] as String : null,
    bodyOmitted: decoded['bodyOmitted'] == true,
    bodyTruncated: _isClipped(decoded['responseBody']) ||
        _isClipped(decoded['requestBody']),
    initiator: _initiatorFor(kind),
  );
}

String _initiatorFor(String kind) {
  switch (kind) {
    case 'xhr':
      return 'XHR';
    case 'beacon':
      return 'Beacon';
    case 'eventsource':
      return 'EventSource';
    case 'websocket':
      return 'WebSocket';
    default:
      return 'Fetch';
  }
}

Map<String, String> _stringMap(Object? raw) {
  if (raw is! Map) return const {};
  final out = <String, String>{};
  raw.forEach((key, value) {
    if (value == null) return;
    out['$key'] = '$value';
  });
  return out;
}

String? _clip(Object? raw) {
  if (raw is! String || raw.isEmpty) return null;
  if (raw.length <= kMaxStoredBodyChars) return raw;
  return raw.substring(0, kMaxStoredBodyChars);
}

bool _isClipped(Object? raw) =>
    raw is String && raw.length > kMaxStoredBodyChars;

String _hostPort(Uri target) {
  final port = target.hasPort ? target.port : null;
  if (port == null || port == _defaultPort(target.scheme)) return target.host;
  return '${target.host}:$port';
}

int? _defaultPort(String scheme) {
  if (scheme == 'http') return 80;
  if (scheme == 'https') return 443;
  return null;
}
