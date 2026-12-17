import 'dart:convert';
import 'dart:io';

import 'package:dn_device_preview/devtools/js_network_probe.dart';
import 'package:dn_device_preview/devtools/network_proxy.dart';
import 'package:test/test.dart';

void main() {
  test('root-relative proxy requests keep the upstream host', () {
    final upstream = Uri.parse('https://qanoroo-app.vercel.app');
    final page = Uri.parse('http://127.0.0.1:4321/decisions/new?x=1');
    expect(
      joinUpstream(upstream, page).toString(),
      'https://qanoroo-app.vercel.app/decisions/new?x=1',
    );
    final cross = Uri.parse(
      'http://127.0.0.1:4321/__dn/x/https/77.216.138.44/api/v1/items',
    );
    expect(
      crossOriginTarget(cross).toString(),
      'https://77.216.138.44/api/v1/items',
    );
    expect(
      rewriteProxyLocation(
        location: '/decisions/new',
        base: Uri.parse('https://qanoroo-app.vercel.app/'),
        upstream: upstream,
        port: 4321,
      ),
      'http://127.0.0.1:4321/decisions/new',
    );
  });

  test('probe script replaces every browser network API', () {
    final script = networkProbeScript(
      upstreamOrigin: 'https://qanoroo-app.vercel.app',
    );
    expect(script, contains('window.fetch = function'));
    expect(script, contains('XMLHttpRequest'));
    expect(script, contains('navigator.sendBeacon = function'));
    expect(script, contains('window.EventSource = WrappedES'));
    expect(script, contains('window.WebSocket = WrappedWS'));
    expect(script, isNot(contains('</script>')));
    final html = injectNetworkProbe(
        '<html><head><title>q</title></head></html>', script);
    expect(html.indexOf('<script>'), lessThan(html.indexOf('<title>')));
  });

  test('parses a fetch callback into method, body, and status', () {
    final report = parseJsNetworkReport(
      jsonEncode({
        'id': 'js-4',
        'phase': 'end',
        'kind': 'fetch',
        'url': 'https://qanoroo-app.vercel.app/api/neural-context',
        'method': 'POST',
        'requestHeaders': {'Content-Type': 'application/json'},
        'requestBody': '{"prompt":"hi"}',
        'status': 200,
        'statusText': 'OK',
        'mime': 'application/json',
        'responseHeaders': {'content-type': 'application/json'},
        'responseBody': '{"ok":true}',
        'durationMs': 18,
      }),
    );
    expect(report, isNotNull);
    expect(report!.method, 'POST');
    expect(report.requestBody, '{"prompt":"hi"}');
    expect(report.status, 200);
    expect(report.initiator, 'Fetch');
    expect(report.networkKind.name, 'fetch');
  });

  test('rewriteSetCookie keeps the pair and drops Domain and Secure', () {
    expect(
      rewriteSetCookie(
          'session=abc; Domain=qanoroo-app.vercel.app; Secure; SameSite=None'),
      'session=abc; SameSite=Lax',
    );
  });

  test('proxy injects the probe and records a real fetch callback', () async {
    final upstream = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    upstream.listen((request) async {
      if (request.uri.path == '/api/neural-context') {
        final body = await utf8.decodeStream(request);
        request.response.statusCode = 201;
        request.response.headers.set('content-type', 'application/json');
        request.response.write('{"got":${jsonEncode(body)}}');
        await request.response.close();
        return;
      }
      if (request.uri.path == '/app.js') {
        request.response.headers.set('content-type', 'text/javascript');
        request.response.write('fetch("/api/neural-context",{method:"POST"})');
        await request.response.close();
        return;
      }
      request.response.headers.set('content-type', 'text/html; charset=utf-8');
      request.response.write(
        '<html><head><title>q</title></head><body></body></html>',
      );
      await request.response.close();
    });

    final probes = <JsNetworkReport>[];
    final exchanges = <JsNetworkReport>[];
    final proxy = NetworkProxy(
      onProbe: probes.add,
      onExchange: exchanges.add,
    );
    await proxy.start();
    final client = HttpClient();
    try {
      final pageUrl = proxy.wrap('http://127.0.0.1:${upstream.port}/');
      final page = await _get(client, Uri.parse(pageUrl), {
        'accept': 'text/html',
      });
      expect(page.status, 200);
      expect(page.body, contains('window.fetch = function'));
      expect(page.body.indexOf('window.fetch = function'),
          lessThan(page.body.indexOf('<title>')));

      final scriptUrl = proxy.wrap('http://127.0.0.1:${upstream.port}/app.js');
      final script =
          await _get(client, Uri.parse(scriptUrl), {'accept': '*/*'});
      expect(script.status, 200);
      expect(script.body, contains('neural-context'));
      expect(
        exchanges.map((entry) => entry.url),
        contains('http://127.0.0.1:${upstream.port}/app.js'),
      );
      expect(
        exchanges.any((entry) => entry.isMainFrame && entry.url.endsWith('/')),
        isTrue,
      );

      final report = jsonEncode({
        'id': 'js-1',
        'phase': 'end',
        'kind': 'fetch',
        'url': 'http://127.0.0.1:${upstream.port}/api/neural-context',
        'method': 'POST',
        'requestBody': '{"prompt":"hi"}',
        'status': 201,
        'responseBody': '{"got":"{\\"prompt\\":\\"hi\\"}"}',
      });
      final logged = await _post(
        client,
        Uri.parse('http://127.0.0.1:${proxy.port}/__dn/log'),
        report,
      );
      expect(logged.status, 204);
      expect(probes, hasLength(1));
      expect(probes.single.method, 'POST');
      expect(probes.single.requestBody, '{"prompt":"hi"}');

      final api = proxy.wrap(
        'http://127.0.0.1:${upstream.port}/api/neural-context',
      );
      final forwarded = await _post(
        client,
        Uri.parse(api),
        '{"prompt":"hi"}',
        headers: {'x-dn-probe': '1', 'content-type': 'application/json'},
      );
      expect(forwarded.status, 201);
      expect(forwarded.body, contains('prompt'));
      expect(
        exchanges.where((entry) => entry.url.contains('neural-context')),
        isEmpty,
      );
    } finally {
      client.close(force: true);
      await proxy.close();
      await upstream.close(force: true);
    }
  });
}

class _Response {
  _Response(this.status, this.body);
  final int status;
  final String body;
}

Future<_Response> _get(
    HttpClient client, Uri uri, Map<String, String> headers) {
  return _send(client, 'GET', uri, null, headers);
}

Future<_Response> _post(
  HttpClient client,
  Uri uri,
  String body, {
  Map<String, String> headers = const {},
}) {
  return _send(client, 'POST', uri, body, headers);
}

Future<_Response> _send(
  HttpClient client,
  String method,
  Uri uri,
  String? body,
  Map<String, String> headers,
) async {
  final request = await client.openUrl(method, uri);
  headers.forEach(request.headers.set);
  if (body != null) request.write(body);
  final response = await request.close();
  final text = await response.transform(utf8.decoder).join();
  return _Response(response.statusCode, text);
}
