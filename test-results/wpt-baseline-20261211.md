# WPT baseline: consumer-critical areas

Run: 2026-12-11 00:38, 4,825 tests, 3,351 seconds (56 min).
Areas: fetch, xhr, cookies, storage, FileAPI, url, encoding, dom/nodes, dom/events,
html/semantics/forms, css/cssom.
Browser: debug `servoshell.exe` at `D:/Development/servo/target/debug`.
Raw results: `wpt-raw-consumer-20261211-003824.log` (JSON, one record per line).
Console output: `wpt-console-consumer-20261211-003824.txt`.

## Totals

| Tests | Count |
| --- | --- |
| Tests reported | 4,825 |
| OK (all subtests pass) | 3,959 |
| PASS (reftest pass) | 203 |
| FAIL (reftest fail) | 54 |
| ERROR | 508 |
| TIMEOUT | 85 |
| CRASH | 10 |
| SKIP | 5 |
| PRECONDITION_FAILED | 1 |

Subtests: 1,198,122 pass, 4,895 fail, 53 timeout, 9 precondition failed, 256 not run.

## By area

| Area | Tests | OK | ERROR | TIMEOUT | CRASH |
| --- | --- | --- | --- | --- | --- |
| encoding | 1,349 | 1,320 | 20 | 0 | 2 |
| fetch | 967 | 581 | 345 | 22 | 0 |
| html | 751 | 530 | 9 | 45 | 2 |
| dom | 671 | 600 | 16 | 11 | 6 |
| xhr | 442 | 437 | 3 | 2 | 0 |
| css | 305 | 274 | 0 | 0 | 0 |
| FileAPI | 116 | 105 | 7 | 1 | 0 |
| cookies | 89 | 33 | 52 | 4 | 0 |
| url | 79 | 79 | 0 | 0 | 0 |
| storage | 56 | 0 | 56 | 0 | 0 |

## Why the numbers are not yet a true baseline

### 1. Every HTTPS test page fails to load (336 of 339 https tests)

The browser window shows "Error loading page". The network log says:

```
WARN net::http_loader network error:
hyper_util::client::legacy::Error(SendRequest,
  hyper::Error(Io, Os { code: 10054, kind: ConnectionReset,
  message: "An existing connection was forcibly closed by the remote host." }))
```

The WPT HTTPS server closes the TLS connection. The browser is started by the test
runner with `--ignore-certificate-errors --certificate-path ...cacert.pem`, so this
is not a certificate rejection. All cookies, storage, samesite and service worker
tests that use `https` are therefore unmeasured. Normal HTTPS browsing works: a
WebDriver check on `https://example.com/` passes (`isSecureContext === true`), so
this is a test setup problem, not a broken TLS stack.

`storage` shows 0/56 because every storage test is `https`.

### 2. 490 tests stop with "window.__wptrunner_process_next_event is not a function"

The test runner calls its resume script, but `testharnessreport.js` (which installs
that function) has not run in the document. 336 of these are the HTTPS problem
above. The others:

- 14 `dom/nodes/*-svg.svg` documents (SVG documents do not run the report script).
- about 30 `.serviceworker.html` and `.sharedworker.html` variants (fetch, FileAPI,
  encoding, dom).

### 3. Real HTTP failures (168 tests)

| Area | Tests | Notes |
| --- | --- | --- |
| html/semantics/forms | 105 | mostly `the-select-element/customizable-select/*` errors and timeouts |
| fetch/metadata | 18 | timeouts (element-img, form-submission, window-location) |
| dom/events | 9 | `scrolling/scrollend-*` timeouts, event dispatch timeouts |
| dom/nodes | 9 | 6 crashes in `NodeList-static-length-getter-tampered-*`, plus `moveBefore` timeouts |
| fetch/orb | 5 | MIME sniffing errors; one test needs HLS playback |
| css/cssom | 3 | `adoptedstylesheets-adopt-*` FAIL |
| encoding/streams | 3 | `decode-utf8` worker errors |
| other | 6 | scattered single tests |

## The crashes

`/dom/nodes/NodeList-static-length-getter-tampered-1.html` (and `-2`, `-3`, and the
`indexOf` variants) kill the browser process. The same script run through WebDriver
does not crash, and returns `50` where the test expects `-1`: the tampered `length`
getter is not honoured after repeated indexing. Debug builds use about 2 GB per
browser, so the crash may also be memory pressure from 5 million indexed reads.

The runner starts Servo with `--hard-fail`. A single load error (for example an
HTTPS page) ends the browser process, which the runner reports as CRASH. This is
why some crashes appear in areas that are not crashing at all.

## Fix order proposed

1. HTTPS test pages: find why the WPT TLS server resets Servo's handshake. This
   unlocks cookies, storage, samesite and service worker coverage (about 340 tests
   and the consumer-critical half of fetch).
2. Forms: customizable `<select>` (105 tests). Dropdowns are on almost every web
   shop and login page.
3. Crash handling: the NodeList crash and `--hard-fail` in the test profile. A page
   that fails to load must not end the browser.

## Reproduce

```
cd shinobi-browser/engine/servo
CARGO_TARGET_DIR=D:/Development/servo/target ./mach test-wpt \
  --log-raw ../../test-results/wpt-raw-consumer.log \
  fetch xhr cookies storage FileAPI url encoding dom/nodes dom/events \
  html/semantics/forms css/cssom
```

Summarise a raw log with `python test-results/summarise-wpt.py <raw.log>`.
