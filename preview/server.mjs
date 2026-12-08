#!/usr/bin/env node
// Zero-dependency static preview server for `dngo build preview`.
import { createServer } from 'node:http';
import { existsSync, readFileSync, statSync } from 'node:fs';
import { createReadStream } from 'node:fs';
import { extname, join, resolve, sep } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = resolve(fileURLToPath(new URL('.', import.meta.url)));
const port = Number(process.env.PORT || 4173);
const host = process.env.HOST || '0.0.0.0';

const types = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'application/javascript; charset=utf-8',
  '.mjs': 'application/javascript; charset=utf-8',
  '.json': 'application/json; charset=utf-8',
  '.ast': 'application/octet-stream',
  '.png': 'image/png',
  '.jpg': 'image/jpeg',
  '.jpeg': 'image/jpeg',
  '.gif': 'image/gif',
  '.webp': 'image/webp',
  '.svg': 'image/svg+xml',
  '.ico': 'image/x-icon',
  '.ttf': 'font/ttf',
  '.otf': 'font/otf',
  '.woff': 'font/woff',
  '.woff2': 'font/woff2',
  '.mp3': 'audio/mpeg',
  '.wav': 'audio/wav',
  '.ogg': 'audio/ogg',
  '.mp4': 'video/mp4',
  '.webm': 'video/webm',
  '.txt': 'text/plain; charset=utf-8',
  '.css': 'text/css; charset=utf-8',
  '.pdf': 'application/pdf',
};

function origin(req) {
  const proto = req.headers['x-forwarded-proto'] || (req.socket.encrypted ? 'https' : 'http');
  const host = req.headers.host || `localhost:${port}`;
  return `${proto}://${host}`;
}

function abs(value, base) {
  if (typeof value !== 'string' || value.length === 0) return value;
  if (/^[a-z][a-z0-9+.-]*:/i.test(value)) return value;
  return new URL(value, base + '/').toString();
}

function manifestFor(req) {
  const raw = JSON.parse(readFileSync(join(root, 'manifest.json'), 'utf8'));
  const base = origin(req);
  raw.serverUrl = base;
  for (const key of ['astUrl', 'splashUrl', 'iconUrl', 'serverComponentsUrl']) {
    if (raw[key]) raw[key] = abs(raw[key], base);
  }
  for (const list of ['iconFonts', 'fonts']) {
    for (const entry of raw[list] || []) {
      if (entry && entry.url) entry.url = abs(entry.url, base);
    }
  }
  for (const entry of Object.values(raw.serverComponents || {})) {
    if (entry && entry.url) entry.url = abs(entry.url, base);
  }
  return JSON.stringify(raw);
}

function sendJson(req, res, body) {
  const payload = Buffer.from(body);
  res.writeHead(200, {
    'content-type': 'application/json; charset=utf-8',
    'content-length': payload.length,
    'cache-control': 'no-cache, no-store, must-revalidate',
    'access-control-allow-origin': '*',
  });
  res.end(req.method === 'HEAD' ? undefined : payload);
}

const IMMUTABLE_MAX_AGE = 31536000;

function isAstArtifact(pathname) {
  const lower = pathname.toLowerCase();
  return (
    lower.endsWith('.ast') ||
    lower.endsWith('.ast.patch') ||
    lower.endsWith('/manifest.json') ||
    lower.endsWith('/assets.json') ||
    lower.endsWith('client-module-index.json')
  );
}

function isCacheableAsset(pathname) {
  const lower = pathname.toLowerCase();
  return lower.startsWith('/assets/') || lower.startsWith('/fonts/');
}

function sendUncached(req, res, file) {
  const body = readFileSync(file);
  res.writeHead(200, {
    'content-type': types[extname(file).toLowerCase()] || 'application/octet-stream',
    'content-length': body.length,
    'cache-control': 'no-cache, no-store, must-revalidate',
    pragma: 'no-cache',
    expires: '0',
    'access-control-allow-origin': '*',
  });
  res.end(req.method === 'HEAD' ? undefined : body);
}

function resolveRequestPath(pathname) {
  let clean = decodeURIComponent(pathname);
  if (clean.includes('..')) return null;
  clean = clean.replace(/^\/+/, '');
  let file = resolve(join(root, clean));
  if (file !== root && !file.startsWith(root + sep)) return null;
  if (!existsSync(file) && clean.startsWith('server-components/')) {
    file = resolve(join(root, clean.replace('server-components/', 'server_components/')));
  }
  return file;
}

function sendFile(req, res, file, { immutable = false, revalidate = false } = {}) {
  const stat = statSync(file);
  if (stat.isDirectory()) {
    file = join(file, 'index.html');
    if (!existsSync(file)) return sendNotFound(res);
    return sendFile(req, res, file, { immutable, revalidate });
  }
  const etag = `"${stat.mtimeMs.toString(16)}-${stat.size.toString(16)}"`;
  if (revalidate && req.headers['if-none-match'] === etag) {
    res.writeHead(304, { etag, 'access-control-allow-origin': '*', 'cache-control': 'public, no-cache' });
    return res.end();
  }
  res.writeHead(200, {
    'content-type': types[extname(file).toLowerCase()] || 'application/octet-stream',
    'content-length': stat.size,
    etag,
    'cache-control': immutable
      ? `public, max-age=${IMMUTABLE_MAX_AGE}, immutable`
      : 'public, no-cache',
    'access-control-allow-origin': '*',
    'access-control-expose-headers': 'ETag',
  });
  if (req.method === 'HEAD') return res.end();
  createReadStream(file).pipe(res);
}

function sendNotFound(res) {
  res.writeHead(404, { 'content-type': 'text/plain; charset=utf-8', 'access-control-allow-origin': '*' });
  res.end('404 Not Found');
}

createServer((req, res) => {
  try {
    const url = new URL(req.url || '/', 'http://localhost');
    const pathname = url.pathname;
    if (pathname === '/health') return sendJson(req, res, JSON.stringify({ status: 'ok' }));
    if (pathname === '/manifest.json') return sendJson(req, res, manifestFor(req));
    if (pathname === '/' || pathname === '/index.html') {
      return sendUncached(req, res, join(root, 'index.html'));
    }
    const file = resolveRequestPath(pathname);
    if (file && existsSync(file)) {
      const asset = isCacheableAsset(pathname);
      if (!asset && isAstArtifact(pathname)) return sendUncached(req, res, file);
      const versioned = url.searchParams.get('v');
      return sendFile(req, res, file, {
        immutable: asset && Boolean(versioned),
        revalidate: asset && !versioned,
      });
    }
    sendNotFound(res);
  } catch (error) {
    res.writeHead(500, { 'content-type': 'text/plain; charset=utf-8' });
    res.end(`500 ${error}`);
  }
}).listen(port, host, () => {
  console.log(`DartNative Go preview: http://localhost:${port}`);
  console.log(`Serving ${root}`);
});
