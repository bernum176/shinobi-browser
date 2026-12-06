# Shinobi Browser

A lightweight, privacy-conscious desktop browser project built with **Rust** and intended to use the **Servo** browser engine.

> **Project status:** Early scaffold / development in progress. This repository is not yet a functional web browser. The current Rust program is a buildable starting point; Servo rendering, the desktop window, navigation, tabs, downloads, and other browser features still need to be implemented.

## Project goals

- Lightweight startup and resource usage
- A clean, minimal desktop interface
- Privacy-respecting defaults and transparent behavior
- Windows-first development, with portability considered where practical
- Open-source development and community contributions

## Planned architecture

- **Language:** Rust
- **Browser engine:** Servo (planned; not yet integrated)
- **Build system:** Cargo
- **Initial target:** 64-bit Windows
- **Source hosting:** GitHub

The browser UI and Servo embedding layer will be selected after validating the current Servo embedding options on the target Windows environment. Avoid treating Servo's internal shell as a drop-in browser library without checking the current official documentation.

## Current status

| Area | Status |
|---|---|
| Rust project scaffold | Done |
| Cargo build | Ready to verify |
| GitHub project documentation | Initial |
| Servo integration | Not started |
| Desktop window and UI | Not started |
| Web page rendering | Not started |
| Tabs and navigation | Not started |
| Bookmarks and history | Not started |
| Downloads and permissions | Not started |
| Installer and release packaging | Not started |

## Prerequisites

For Windows development:

1. Install Rust using [rustup](https://rustup.rs/).
2. Install [Git for Windows](https://git-scm.com/downloads/win).
3. Install [Visual Studio Community](https://visualstudio.microsoft.com/vs/community/) with **Desktop development with C++**, MSVC build tools, and a Windows SDK.
4. Install Python 3 and [uv](https://docs.astral.sh/uv/) when following Servo's build instructions.

Check the Rust installation in PowerShell:

```powershell
rustc --version
cargo --version
rustup --version
git --version
```

## Build the current scaffold

```powershell
git clone https://github.com/YOUR_GITHUB_USERNAME/shinobi-browser.git
cd shinobi-browser
cargo build
cargo run
```

The current program prints a project banner. It does not render web pages yet.

## Servo development

Servo is maintained separately from this repository. Follow its official, up-to-date build and embedding documentation:

- [Servo repository](https://github.com/servo/servo)
- [Servo Book](https://book.servo.org/)
- [Servo API documentation](https://docs.rs/servo/)
- [Servo project website](https://servo.org/)

Do not assume that an older embedding example or API is still current. The next engineering milestone is to build Servo on the target Windows machine and validate the supported embedding approach before adding a dependency to this project.

## Repository layout

```text
shinobi-browser/
├── .github/
│   ├── ISSUE_TEMPLATE/
│   └── workflows/
├── docs/
├── src/
│   └── main.rs
├── .gitignore
├── rustfmt.toml
├── Cargo.toml
├── CONTRIBUTING.md
├── LICENSE
├── README.md
└── SECURITY.md
```

## Roadmap

- [ ] Verify the Rust toolchain on Windows
- [ ] Build Servo from its official source
- [ ] Choose and validate the Servo embedding approach
- [ ] Create the first desktop window
- [ ] Render a web page
- [ ] Add address bar and navigation controls
- [ ] Add tabs and keyboard shortcuts
- [ ] Add bookmarks and history
- [ ] Add downloads and permission controls
- [ ] Add privacy settings and private browsing
- [ ] Profile memory, CPU, and startup time
- [ ] Package Windows builds and publish releases

## License

The Shinobi project scaffold is licensed under the MIT License; see [LICENSE](LICENSE).

Servo and other third-party components retain their own licenses and notices. Before distributing a build that includes Servo, review the applicable licenses and include all required notices. Licensing this repository under MIT does not relicense Servo.
