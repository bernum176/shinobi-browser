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
