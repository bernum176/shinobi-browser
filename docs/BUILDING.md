# Building Shinobi Browser

Shinobi currently uses the Servo Servoshell build system. The root Cargo package is scaffolding and does not build the browser executable.

## Windows prerequisites

Install Git for Windows, Rust, Visual Studio with the Desktop development with C++ workload and Windows SDK, Python 3, uv, and the other prerequisites listed in the [Servo Book](https://book.servo.org/).

## Clone

```powershell
git clone --recurse-submodules https://github.com/bernum176/shinobi-browser.git
Set-Location shinobi-browser
```

For an existing clone without initialized submodules:

```powershell
git submodule update --init --recursive
```

## Bootstrap and build

Run from the repository root:

```powershell
.\scripts\bootstrap-servo.ps1 -Build
```

The script verifies the pinned Servo revision, applies the Shinobi patch safely, and runs Servo's development build. Without `-Build`, it only prepares the checkout.

The script deliberately does not reset or clean Servo if the patch cannot be applied cleanly. Review unexpected local modifications instead of discarding them.

## Build output

Servo produces the executable through Cargo. Set `CARGO_TARGET_DIR` before running the script if you want build artifacts stored outside the repository. Otherwise, Cargo uses its default target directory under the Servo checkout.

A first build can take considerable time and disk space. Follow Servo's documentation for platform-specific dependencies and troubleshooting.

Servo makes `target\release\servoshell.exe`. The Cargo binary name stays
`servoshell` on purpose, because Servo's tools and tests look for that name.

## Package the Windows build

Run from the repository root:

```powershell
.\scripts\package-windows.ps1
```

The script builds a release binary and copies it to `dist\Shinobi\Shinobi.exe`,
copies the runtime DLLs beside it (ANGLE `libEGL.dll` and `libGLESv2.dll`, the
MSVC runtime), copies the Shinobi assets, keeps the replaced executable in
`backups\`, and prints the Windows file properties of the new file.

Without those runtime DLLs the window stops at `egl function was not loaded`,
so the copy is part of the package step, not a manual extra. The script also
copies Servo's `resources` folder beside the exe; without it the app logs
`Can't find resources directory` and resource pages stay blank.

Options:

- `-GStreamerRoot <install root>`: copy the GStreamer runtime from this folder
  (it holds `bin`, `lib` and `libexec`). Without the flag, the script uses the
  runtime Servo put in `<target>\dependencies\gstreamer\1.0\msvc_X86_64`, and
  keeps the files already in `dist\Shinobi` when there is none.
- `-SkipBuild`: copy the present build without compiling again.
- `-TargetDir <path>`: read the build from another Cargo target directory.

Start the package with `dist\Shinobi\Launch Shinobi.cmd`, which sets the
GStreamer paths and then starts `Shinobi.exe`.
