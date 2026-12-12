"""Deploy a static folder to Cloudflare Pages with the Direct Upload API.

Env vars:
  CF_TOKEN    Cloudflare API token with Account > Cloudflare Pages > Edit
  CF_ACCOUNT  32-character account id
  CF_PROJECT  Pages project name (default shinobi-browser)

Usage: python cf-pages-deploy.py [folder]   (default: site)
"""

import base64
import hashlib
import json
import mimetypes
import os
import sys
import urllib.request
import urllib.error

BASE = "https://api.cloudflare.com/client/v4"
TOKEN = os.environ["CF_TOKEN"]
ACCOUNT = os.environ["CF_ACCOUNT"]
PROJECT = os.environ.get("CF_PROJECT", "shinobi-browser")
FOLDER = sys.argv[1] if len(sys.argv) > 1 else "site"


def call(method, path, body=None, auth=None, ok_missing=False):
    url = BASE + path
    data = None
    headers = {}
    if auth is not None:
        headers["Authorization"] = "Bearer " + auth
    if body is not None:
        data = json.dumps(body).encode()
        headers["Content-Type"] = "application/json"
    req = urllib.request.Request(url, data=data, headers=headers, method=method)
    try:
        with urllib.request.urlopen(req, timeout=120) as r:
            raw = r.read().decode()
    except urllib.error.HTTPError as e:
        raw = e.read().decode()
        if ok_missing:
            return None
        sys.exit("HTTP %s on %s %s\n%s" % (e.code, method, path, raw))
    parsed = json.loads(raw)
    if not parsed.get("success", False):
        sys.exit("API error on %s %s\n%s" % (method, path, raw))
    return parsed.get("result")


def post_multipart(path, fields, auth):
    """Wrangler sends the manifest as a multipart form field, not as JSON."""
    boundary = "----cfpages%s" % os.urandom(8).hex()
    parts = []
    for name, value in fields.items():
        parts.append(
            ("--%s\r\nContent-Disposition: form-data; name=\"%s\"\r\n\r\n%s\r\n" % (boundary, name, value)).encode()
        )
    body = b"".join(parts) + ("--%s--\r\n" % boundary).encode()
    req = urllib.request.Request(
        BASE + path,
        data=body,
        headers={
            "Authorization": "Bearer " + auth,
            "Content-Type": "multipart/form-data; boundary=" + boundary,
        },
        method="POST",
    )
    try:
        with urllib.request.urlopen(req, timeout=180) as r:
            raw = r.read().decode()
    except urllib.error.HTTPError as e:
        sys.exit("HTTP %s on POST %s\n%s" % (e.code, path, e.read().decode()))
    parsed = json.loads(raw)
    if not parsed.get("success", False):
        sys.exit("API error on POST %s\n%s" % (path, raw))
    return parsed.get("result")


def collect(folder):
    files = {}
    for root, _dirs, names in os.walk(folder):
        for name in names:
            full = os.path.join(root, name)
            rel = "/" + os.path.relpath(full, folder).replace(os.sep, "/")
            with open(full, "rb") as f:
                content = f.read()
            digest = hashlib.sha256(content).hexdigest()[:32]
            ctype = mimetypes.guess_type(full)[0] or "application/octet-stream"
            files[rel] = (digest, content, ctype)
    return files


def main():
    files = collect(FOLDER)
    print("files:", ", ".join("%s (%d B)" % (p, len(v[1])) for p, v in files.items()))

    jwt = call("GET", "/accounts/%s/pages/projects/%s/upload-token" % (ACCOUNT, PROJECT), auth=TOKEN)["jwt"]

    assets = [
        {
            "key": digest,
            "value": base64.b64encode(content).decode(),
            "base64": True,
            "metadata": {"contentType": ctype},
        }
        for (digest, content, ctype) in files.values()
    ]
    up = call("POST", "/pages/assets/upload", body=assets, auth=jwt, ok_missing=True)
    print("uploaded assets:", up)
    ups = call("POST", "/pages/assets/upsert-hashes",
               body={"hashes": [v[0] for v in files.values()]}, auth=jwt, ok_missing=True)
    print("upsert:", ups)

    manifest = {path: v[0] for path, v in files.items()}
    dep = post_multipart(
        "/accounts/%s/pages/projects/%s/deployments" % (ACCOUNT, PROJECT),
        {"manifest": json.dumps(manifest)},
        TOKEN,
    )
    print("deployment:", dep.get("id"), dep.get("url"))
    print("stage:", dep.get("latest_stage", {}).get("name"))


if __name__ == "__main__":
    main()
