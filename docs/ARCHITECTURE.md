# Shinobi architecture

## Current execution model

Shinobi currently builds on Servo's Servoshell application. The pinned Servo source is a Git submodule under `engine/servo`. Shinobi-specific modifications to Servoshell are maintained as `patches/servo-shinobi.patch` and applied by `scripts/bootstrap-servo.ps1`.

The browser executable is built by Servo's `mach` build system from the submodule checkout. The root Cargo package is currently repository scaffolding; it is not the browser executable entry point.

## UI and rendering boundary

- **Shinobi browser chrome:** Rust and egui.
- **Shinobi New Tab:** native Rust/egui UI, with the bundled Shinobi logo.
- **Ordinary web pages:** rendered by Servo.
- **Startup homepage and Home navigation:** the configured Shinobi website.
- **New Tab and New Window:** the internal native Shinobi New Tab experience.

Do not implement browser chrome or the native New Tab using HTML, CSS or JavaScript.

## Patch and engine policy

- Keep the Servo submodule pinned to the revision recorded in the repository.
- Keep Shinobi changes as a reviewable patch until a deliberate upstreaming or maintained fork strategy is chosen.
- Do not apply the patch to an arbitrary Servo revision.
- Do not reset or clean a contributor's Servo checkout as part of bootstrap.
- Treat Servo engine support, Servoshell integration and verified Shinobi user-facing behaviour as separate capability states.

## Planned product modules

These are architectural directions, not existing completed modules:

- application lifecycle and browser state
- tab and window management
- navigation and address-bar state
- bookmarks and history persistence
- downloads and file interactions
- profile, settings and session restore
- permissions and privacy policy
- automated compatibility and regression tests

Introduce modules where they fit the existing Servo integration and APIs; do not duplicate engine functionality unnecessarily.
