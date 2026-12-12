# Website deploy: 2026-12-12

Change: removed cards "02 · Chrome: Rust and egui" and "03 · Path: open"
from the "HOW IT IS BUILT" band. Card 01 "Engine: Servo" stays, and its row
is now a two-column grid.

Deployed from `shinobi-browser/site/` with the Cloudflare Pages Direct
Upload API. Project `shinobi-browser`, account `2263fa135ada0bec84e9777060534a87`.

## Result (seen with curl, 2026-12-12T04:24Z)

| check | result |
|---|---|
| `/` | `200`, 6977 bytes |
| card "Engine: Servo" in `/` | present (1 match) |
| card "Chrome: Rust and egui" | gone (0 matches) |
| card "Path: open" | gone (0 matches) |
| `/style.css` | `200`, `text/css`, 6396 bytes |
| `/logo.png` | `200`, `image/png`, 14326 bytes |
| `/wordmark.png` | `200`, `image/png`, 362100 bytes |
| `index.html` MD5, local vs live | `b3198c0dc324f14c3dd1c69c2359a96e` on both |
| `style.css` MD5, local vs live | `a8093351efe7cf4db8fd85304ebe2681` on both |

The live page was not opened in a browser window. The same files were seen in
the local preview before the upload.

Deployment: `689a2125-a311-4bff-8624-af69b8299013`,
`https://689a2125.shinobi-browser.pages.dev`, stage `deploy success`.

## Direct Upload in four steps

`shinobi-browser/.freebuff/cf-pages-deploy.py` does this (no Node, no wrangler):

1. `GET /accounts/{account}/pages/projects/{project}/upload-token` with the
   API token. The answer holds a short-lived JWT.
2. `POST /pages/assets/upload` with the JWT. Body: JSON list of
   `{key, value (base64), base64: true, metadata: {contentType}}`, where `key`
   is the first 32 hex characters of the file's SHA-256.
3. `POST /pages/assets/upsert-hashes` with the JWT (optional).
4. `POST /accounts/{account}/pages/projects/{project}/deployments` with the
   API token. Body: **multipart form data** with one field, `manifest`, a JSON
   string that maps export paths (`/index.html`) to the hashes.

Env: `CF_TOKEN` (Account → Cloudflare Pages → Edit), `CF_ACCOUNT`, `CF_PROJECT`.

Two traps found today:

- A JSON body with a `manifest` object is accepted but ignored. The project is
  linked to GitHub, so Cloudflare builds from the Git branch instead. That
  build fails: "Pages only supports up to 20,000 files". Use multipart.
- `POST` on `upload-token` gives `405`. It must be `GET`.

## Token

The token for this deploy is not in the repo. Revoke or rotate it in
dash.cloudflare.com → My Profile → API Tokens after use.
