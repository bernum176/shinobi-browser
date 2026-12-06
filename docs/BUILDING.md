# Building Shinobi Browser

See the [project README](../README.md) for product status, architecture and the current Windows build instructions.

## Reproducible Servo setup

Run from the repository root:

```powershell
.\\scripts\\bootstrap-servo.ps1 -Build
```

The script initializes the pinned Servo submodule, verifies its exact revision, applies the Shinobi patch safely, and optionally builds Servoshell.

Use `-Build` to compile. Without it, the script only prepares the checkout.

Servo's first build can take considerable time and disk space. Install the prerequisites documented in the [Servo Book](https://book.servo.org/) before building.

The browser executable is produced by Servo's build system. `CARGO_TARGET_DIR`, when set, controls the Cargo target output directory.

## Roadmap

- [x] Rust/egui-based Shinobi branding and native New Tab in Servoshell
- [x] Pin Servo as a Git submodule
- [x] Track Shinobi-specific Servo changes as a patch
- [ ] Reproducible Windows bootstrap and build on a clean machine
- [ ] Complete browser navigation and tab workflows
- [ ] Application menu, bookmarks and bookmarks bar
- [ ] Persistent profile, history and session restore
- [ ] Downloads manager and browser prompts
- [ ] Site permissions, privacy and security controls
- [ ] Web compatibility, media and storage validation
- [ ] Automated regression testing and release engineering

Roadmap checkboxes describe project work, not a claim of consumer-ready completeness.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md). Contributions should preserve the Rust/egui browser UI requirement and should not silently change the pinned Servo revision.

## Licensing

Shinobi's own project files are licensed under the MIT License; see [LICENSE](LICENSE). Servo is a separate project and retains its own license, notices and third-party obligations. The Shinobi patch modifies Servo files that are subject to Servo's licensing terms. Review and include all required notices before redistributing builds.
