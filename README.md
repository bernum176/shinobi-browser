# Shinobi Browser

Shinobi is an open-source, Windows-first desktop browser project built in Rust on top of the [Servo](https://github.com/servo/servo) browser engine.

> **Development status:** early development. Shinobi has a working Servo-based desktop build with custom branding and a native Rust/egui New Tab page. It is not yet a consumer-ready browser. Browser-product features, compatibility, privacy controls, persistence, testing and release engineering remain under development.

## Product direction

- Use Servo's existing engine and browser integration capabilities rather than reimplementing web-platform features.
- Build the missing browser-product layer in Rust/egui.
- Keep browser chrome and the native New Tab interface free of HTML, CSS and JavaScript.
- Use Servo for normal web content.
- Maintain a pinned Servo revision and a reproducible patch/bootstrap workflow.
- Develop transparently in public; do not describe the project as release-ready until its functionality and security have been validated.

## Current implementation

- Servo is included as a Git submodule at `engine/servo`.
- Shinobi-specific Servo changes are maintained in `patches/servo-shinobi.patch`.
- The pinned Servo revision is `207fbb4363ef5dc0b73743308e431ae2980f9aff`.
- The existing Servoshell-based desktop build includes Shinobi branding and a native Rust/egui New Tab page.
- The root `Cargo.toml` and `src/main.rs` are repository scaffolding; the browser executable is currently built through Servo's `mach` build system, not `cargo run` from the repository root.

## Windows build

### Prerequisites

Install:

1. Git for Windows.
2. Rust using [rustup](https://rustup.rs/).
3. Visual Studio 2022 or later with **Desktop development with C++** and a Windows SDK.
4. Python 3 and [uv](https://docs.astral.sh/uv/) as required by Servo's current build instructions.
5. The additional Windows dependencies required by the pinned Servo revision.

Consult the [Servo Book](https://book.servo.org/) for the supported Windows toolchain and dependency setup.

### Clone with the Servo submodule

```powershell
git clone --recurse-submodules https://github.com/bernum176/shinobi-browser.git
Set-Location shinobi-browser
```

If you already cloned without submodules:

```powershell
git submodule update --init --recursive
```

### Apply Shinobi's pinned Servo integration and build

From the repository root:

```powershell
.\scripts\bootstrap-servo.ps1 -Build
```

The script initializes the Servo submodule at the commit recorded by Shinobi, verifies the expected Servo revision, applies the tracked Shinobi patch (or recognizes when it is already applied), and optionally invokes Servo's development build. It stops rather than resetting or overwriting an unexpected Servo working tree.

To prepare the checkout without compiling:

```powershell
.\scripts\bootstrap-servo.ps1
```

Servo's first build can take considerable time and disk space. Follow Servo's current documentation for platform-specific prerequisites and troubleshooting.

### Build output

The executable is produced by Servo's build system. Its output location depends on the Cargo target directory configured for the build. If `CARGO_TARGET_DIR` is set, Servo uses that directory; otherwise Cargo uses the engine checkout's default target directory.

The Shinobi repository does not commit generated binaries or the `dist/` directory.

### Package the Windows build

Servo makes `target\release\servoshell.exe`. The package copy has the name
`Shinobi.exe`. Run this from the repository root:

```powershell
.\scripts\package-windows.ps1
```

The script builds a release binary, copies it to `dist\Shinobi\Shinobi.exe`,
copies the runtime DLLs that sit next to it (ANGLE `libEGL.dll` and
`libGLESv2.dll`, the MSVC runtime), copies the Shinobi assets and Servo's
`resources` folder, keeps the old executable in `backups\`, and prints the
Windows file properties of the new file. The GStreamer runtime is copied
too: the script finds it in `<target>\dependencies\gstreamer\1.0\msvc_X86_64`
when the build made one, and `-GStreamerRoot <install root>` names another
copy. `-SkipBuild` copies the present build without compiling again.

The Cargo binary name stays `servoshell` on purpose: Servo's own tools and
tests look for `target\release\servoshell.exe`. Only the package copy is named
`Shinobi.exe`. The Windows properties (description, product name, original file
name) come from `[package.metadata.winresource]` in
`engine/servo/ports/servoshell/Cargo.toml`.

## Repository layout

```text
shinobi-browser/
├── .github/                 # Issue templates and CI
├── assets/                  # Shinobi logo and application assets
├── docs/                    # Architecture and build notes
├── engine/servo/             # Pinned Servo Git submodule
├── patches/                 # Shinobi-specific Servo patch
├── scripts/                 # Reproducible development scripts
├── src/                     # Root project scaffolding
├── Cargo.toml
└── README.md
```

## Roadmap

- [x] Rust/egui-based Shinobi branding and native New Tab in Servoshell
- [x] Pin Servo as a Git submodule
- [x] Track Shinobi-specific Servo changes as a patch
- [ ] Reproducible Windows bootstrap and build on a clean machine
- [ ] Complete browser navigation and tab workflows
- [ ] Application menu, bookmarks and bookmarks bar
- [ ] Persistent profile, history and session restore
- [ ] Downloads manager and browser prompts
- [x] Network X-Ray pill: live request count and third-party blocking (development builds)
- [ ] Site permissions, privacy and security controls
- [ ] Web compatibility, media and storage validation
- [ ] Automated regression testing and release engineering

Roadmap checkboxes describe project work, not a claim of consumer-ready completeness.

### Feature order

The next selling features, their order and their time estimates are in
[docs/FEATURES.md](docs/FEATURES.md). The order is: Network X-Ray pill, then the
compatibility fixes, then Checkpoints, then Reader mode and full-text history search.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md). Contributions should preserve the Rust/egui browser UI requirement and should not silently change the pinned Servo revision.

## Licensing

Shinobi's own project files are licensed under the MIT License; see [LICENSE](LICENSE).
The name and the logo are brand marks, not part of the license: see
[TRADEMARKS.md](TRADEMARKS.md). Servo is a separate project and retains its own license, notices and third-party obligations. The Shinobi patch modifies Servo files that are subject to Servo's licensing terms. Review and include all required notices before redistributing builds.
