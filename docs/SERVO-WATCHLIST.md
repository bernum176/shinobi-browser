# Servo issues we follow

These upstream Servo issues block web sites in Shinobi. We wait for upstream
instead of patching around them. Run the checker to see if any of them changed:

```
python shinobi-browser/scripts/check-servo-issues.py
```

Exit code 1 means an issue closed or a pull request merged since the last run.
Run it again with `--update` after you act on the change.

To watch in the background, without a Windows scheduled task:

```
python shinobi-browser/scripts/watch-servo-issues.py
```

It checks every six hours and writes a line to
`shinobi-browser/test-results/servo-watch.log` only when something changes.
Add `--interval 3600` for one hour. The process stops when Freebuff closes.
Use `--once` to run a single check.

## Cloudflare "Verify you are human" loop

- Issue: <https://github.com/servo/servo/issues/34320>
- Root cause: <https://github.com/servo/servo/issues/31973> (iframe loading and
  closing)
- Symptom: the challenge box appears, then the frame is destroyed and rebuilt
  until the page gives up.
- When it closes: update `shinobi-browser/engine/servo`, rebuild, then test
  <https://www.thinkbroadband.com/> and a file site such as
  <https://testfiles.org/>.
- Related report: `shinobi-browser/test-results/wpt-fixes-20261211.md`.

## Media Source Extensions (YouTube, Dailymotion, other streaming sites)

- MSE API issue: <https://github.com/servo/servo/issues/22416>
- GStreamer upgrade pull request (needed first):
  <https://github.com/servo/servo/pull/45152>
- Symptom: YouTube says "Your browser can't play this video". Dailymotion
  loads a blank page. Plain MP4 files play fine.
- When both land: update the engine copy, enable any new media preference in
  `SHINOBI_DEFAULT_PREFS` (`ports/servoshell/prefs.rs`) if upstream adds one,
  rebuild, then test YouTube and Dailymotion. Measure YouTube frame drops with
  `video.getVideoPlaybackQuality()`.
- Fallback if upstream stalls: port the MSE code from Heion (MPL-2.0, same
  licence):
  - Browser: <https://github.com/Goddv/Heion>
  - Servo fork, MSE commit:
    <https://github.com/Goddv/servo/commit/7ab8fbfeed26>
  - Needs the `gstreamer-mse` crate and a patched GStreamer 1.28 on Windows.
  - Heion builds only for macOS and Linux, so the Windows GStreamer build is
    the first step.

## Things we already fixed locally

Do not re-report these when the engine is updated:

- GL video frame output: `media_glvideo_enabled` in `SHINOBI_DEFAULT_PREFS`.
- Site storage and service workers: enabled in `SHINOBI_DEFAULT_PREFS`.
- WebGL 2 and OffscreenCanvas: enabled in `SHINOBI_DEFAULT_PREFS`.
- Browser name shown to sites: standard Firefox user agent and `Mozilla` WebGL
  vendor string.
- TLS close without `close_notify`: handled in `components/net/connector.rs`.
- SameSite cookie context: added in `components/net/http_loader.rs` and
  `components/net/cookie.rs`.
