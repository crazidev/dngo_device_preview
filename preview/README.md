# dn_device_preview — DartNative Go web preview

This directory was produced by `dngo build preview`. It is self-contained: the
compiled AST bundle, project assets, fonts, and a static manifest live here.

## Run locally

```sh
node server.mjs
# or
dngo build preview --serve
```

Then open the printed `dartnativego://` deep link on a device with the
DartNative Go app installed, or paste the printed `http://…` address into the
app.

## Deploy to Vercel / Netlify

The directory is a plain static site; no build step or Node runtime is needed.

```sh
# Vercel
vercel deploy --prod

# Netlify
netlify deploy --dir=. --prod
```

If the site is not deployed at the domain root, pass the public address when
building so manifest URLs are absolute:

```sh
dngo build preview --base-url=https://preview.example.com/my-app
```

When the bundle is served by `server.mjs` or `dngo build preview --serve`, the
manifest is rebased to the request origin automatically, so the same directory
works on localhost, a LAN IP, or a tunnel.

## Files

| File | Purpose |
| :--- | :--- |
| `manifest.json` | Project metadata and bundle URLs consumed by the app. |
| `guest.ast` | Pre-compiled AST bundle (ZIP). |
| `assets/` | Guest `assets/` directory, plus the app icon/splash. |
| `fonts/` | Icon/custom font files fetched on demand. |
| `server-components/` | Optional `@ServerComponent` delta bundles. |
| `index.html` | This landing page and deep-link helper. |
| `server.mjs` | Zero-dependency static server. |
| `vercel.json`, `netlify.toml` | Static-hosting hints (no build step). |
