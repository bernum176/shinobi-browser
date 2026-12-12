# Website deploy: 2026-12-11

Site source: `shinobi-browser/site/`. This folder is the only source. The
deployed files come from it, so the repo and the live site stay together.

Files:

| file          | role                                  |
|---------------|---------------------------------------|
| `index.html`  | the one page                          |
| `style.css`   | dark theme that matches the New Tab   |
| `logo.png`    | copy of `assets/shinobi.png`          |
| `wordmark.png`| copy of `assets/shinobi-wordmark.png` |

No JavaScript, no external fonts, no CDN.

## Live address

`https://shinobi-browser.pages.dev` — Cloudflare Pages project
`shinobi-browser`, Direct Upload (no Git link).

## Result (seen)

Checked from this machine with `curl` after the upload:

- `/` → `200`, 5484 bytes, the page HTML.
- `/style.css` → `200`, `text/css`, 6110 bytes.
- `/logo.png` → `200`, `image/png`, 14326 bytes.
- `/wordmark.png` → `200`, `image/png`, 362100 bytes.
- `nslookup shinobi-browser.pages.dev` gives Cloudflare addresses.
- `/index.html` answers `308` to `/`, which is normal for Pages.
- All four files in `site/` have the same MD5 sum as the live copy, so the
  repo and the deploy match. Example: `index.html` is
  `8558771d7c4ad5b8dfc3193d189f55a7` on both sides.

Not verified: the live page was not opened in a browser window. The same files
were viewed in the local preview before upload
(`site-preview-desktop-20261211.png`, `site-preview-20261211.png`).

## Redeploy from the dashboard

1. Make the change in `shinobi-browser/site/`.
2. In the folder `shinobi-browser`, make the zip again (the files must sit at
   the top of the zip, not in a subfolder):

   ```
   powershell.exe -NoProfile -Command "Compress-Archive -Path 'site/index.html','site/style.css','site/logo.png','site/wordmark.png' -DestinationPath 'site.zip' -Force"
   ```

   `site.zip` is in `.gitignore`; do not commit it.
3. Go to Cloudflare dashboard → **Workers & Pages** → project
   `shinobi-browser`.
4. Click **Create deployment** (or **New deployment**), then upload `site.zip`
   or drag the four files in.
5. Click **Deploy**. It takes a few seconds. Open the address and check the
   page.

The production branch stays `main`. Keep the project name `shinobi-browser`;
another name gives another `*.pages.dev` address.

## Note on the linked Cloudflare app

The Cloudflare connection in this window fails on every call with error
`6003` / `6103`, "Invalid format for X-Auth-Key header". So deploys go through
the dashboard until that link is made again.

Later note: the deploy of 2026-12-12 used the Pages Direct Upload API with an
API token instead of the linked app. See `site-deploy-20261212.md`. The project
also has a GitHub link, but deploys use the API upload, not a Git build.
