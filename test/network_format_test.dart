import 'package:dn_device_preview/devtools/network_format.dart';
import 'package:test/test.dart';

void main() {
  test('pretty-prints and colors JSON keys, strings, numbers, and literals',
      () {
    const raw = '{"name":"Ada","n":1,"ok":true,"tags":["a",null]}';
    final pretty = formatBody(raw, mime: 'application/json');
    expect(pretty, contains('\n'));
    expect(pretty, contains('"name"'));

    final tones = {
      for (final token in colorizeJson(pretty)) token.text: token.tone
    };
    expect(tones['"name"'], JsonTone.key);
    expect(tones['"Ada"'], JsonTone.string);
    expect(tones['"ok"'], JsonTone.key);
    expect(tones['true'], JsonTone.keyword);
    expect(tones['null'], JsonTone.keyword);
    expect(tones['1'], JsonTone.number);
    expect(tones['"a"'], JsonTone.string);
    expect(tones['"tags"'], JsonTone.key);
  });

  test('leaves non-JSON bodies unchanged', () {
    const html = '<html><body>not json</body></html>';
    expect(formatBody(html, mime: 'text/html'), html);
    expect(looksLikeJson(html, 'text/html'), isFalse);
  });

  test('extracts scripts and styles before images', () {
    const html = '''
      <html>
        <img src="/img/logo.png">
        <script src="/static/app.js"></script>
        <link rel="stylesheet" href="/static/app.css">
        <link rel="icon" href="/favicon.ico">
        <a href="/about">skip</a>
        <script>var x = 1;</script>
      </html>
    ''';
    final urls = extractResourceUrls(
      html,
      Uri.parse('https://example.com/docs/index.html'),
    );
    expect(
        urls.first,
        anyOf('https://example.com/static/app.js',
            'https://example.com/static/app.css'));
    expect(urls, contains('https://example.com/static/app.js'));
    expect(urls, contains('https://example.com/static/app.css'));
    expect(urls, contains('https://example.com/img/logo.png'));
    expect(urls, contains('https://example.com/favicon.ico'));
    expect(urls.where((url) => url.contains('about')), isEmpty);
    expect(urls.indexOf('https://example.com/static/app.js'),
        lessThan(urls.indexOf('https://example.com/img/logo.png')));
  });

  test('resolves protocol-relative and relative urls', () {
    final base = Uri.parse('https://cdn.example.com/a/page.html');
    expect(
      resolveResourceUrl('//cdn.example.com/lib.js', base).toString(),
      'https://cdn.example.com/lib.js',
    );
    expect(
      resolveResourceUrl('app.css', base).toString(),
      'https://cdn.example.com/a/app.css',
    );
    expect(resolveResourceUrl('data:image/png;base64,aaaa', base), isNull);
    expect(resolveResourceUrl('javascript:void(0)', base), isNull);
  });

  test('classifies resource kinds and formats sizes', () {
    expect(kindFromUrl('https://x.dev/a.js'), NetworkKind.js);
    expect(kindFromUrl('https://x.dev/a.css'), NetworkKind.css);
    expect(
      kindFromUrl('https://x.dev/v1/users', mime: 'application/json'),
      NetworkKind.fetch,
    );
    expect(
      kindFromUrl('https://x.dev/app.js', isDocument: true),
      NetworkKind.doc,
    );
    expect(formatBytes(512), '512 B');
    expect(formatBytes(1536), '1.5 kB');
    expect(formatDuration(84), '84 ms');
    expect(formatDuration(1500), '1.50 s');
  });

  test('keeps redirects and records fetches declared by a Next page', () {
    const html = '''
      <html><head>
        <link rel="stylesheet" href="/_next/static/app.css">
        <script src="/_next/static/app.js"></script>
        <script>self.__next_f.push([1,"/_next/static/chunk.js"])</script>
        <script>fetch("/api/neural-context",{method:"POST"})</script>
        <img src="/icons/icon.png">
        <a href="/about">skip</a>
      </head></html>
    ''';
    final urls = extractResourceUrls(
      html,
      Uri.parse('https://qanoroo-app.vercel.app/decisions/new'),
    );
    expect(
        urls, contains('https://qanoroo-app.vercel.app/_next/static/app.js'));
    expect(
        urls, contains('https://qanoroo-app.vercel.app/_next/static/app.css'));
    expect(
      urls,
      contains('https://qanoroo-app.vercel.app/_next/static/chunk.js'),
    );
    expect(urls, contains('https://qanoroo-app.vercel.app/api/neural-context'));
    expect(urls, contains('https://qanoroo-app.vercel.app/icons/icon.png'));
    expect(urls.where((url) => url.endsWith('/about')), isEmpty);

    final requests = extractScriptRequests(
      'fetch("/api/neural-context",{method:"POST"})',
      Uri.parse('https://qanoroo-app.vercel.app/'),
    );
    expect(requests, hasLength(1));
    expect(requests.single.method, 'POST');
    expect(
      requests.single.url,
      'https://qanoroo-app.vercel.app/api/neural-context',
    );
  });

  test('a redirect does not replace the log before the page finishes', () {
    expect(
      shouldReplaceNetworkLog(
        preserveLog: false,
        isMainFrame: true,
        pageSettled: false,
        sameDocument: false,
      ),
      isFalse,
    );
    expect(
      shouldReplaceNetworkLog(
        preserveLog: false,
        isMainFrame: true,
        pageSettled: true,
        sameDocument: false,
      ),
      isTrue,
    );
    expect(
      sameDocumentUrl(
        'https://qanoroo-app.vercel.app/decisions/new',
        'https://qanoroo-app.vercel.app/decisions/new?_rsc=abc',
      ),
      isTrue,
    );
  });

  test('query parameters are kept on the log entry', () {
    final uri = Uri.parse('https://api.example.com/search?q=phone&page=2');
    final entry = NetworkLogEntry(
      id: '1',
      url: uri.toString(),
      method: 'GET',
      kind: NetworkKind.fetch,
      isMainFrame: false,
      phase: NetworkPhase.complete,
      startedAt: DateTime.utc(2026, 12, 14),
      query: uri.queryParameters,
      requestHeaders: const {},
      responseHeaders: const {},
      statusCode: 200,
      responseBody: '{"ok":true}',
      mimeType: 'application/json',
    );
    expect(entry.query['q'], 'phone');
    expect(entry.query['page'], '2');
    expect(entry.name, 'search');
    expect(entry.isJsonBody, isTrue);
    expect(statusLabel(entry), '200');
  });
}
