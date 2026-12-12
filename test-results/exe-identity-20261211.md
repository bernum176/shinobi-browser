# Executable identity: 2026-12-11

Goal: the Windows package must say Shinobi, not ServoShell, and the package
folder must be made by one command.

## Changed files

- `engine/servo/ports/servoshell/Cargo.toml` — `[package.metadata.winresource]`:
  `FileDescription` and `ProductName` are now "Shinobi Browser",
  `OriginalFilename` is "Shinobi.exe", `LegalCopyright` is
  "(c) 2026 The Shinobi Browser Authors". The Cargo binary name stays
  `servoshell` on purpose.
- `engine/servo/ports/servoshell/platform/windows/servoshell.exe.manifest` —
  `assemblyIdentity name` is now `shinobi.Shinobi`. The file name is unchanged
  so `build.rs` still finds it.
- `engine/servo/ports/servoshell/prefs.rs` — `embedder_name` is now `shinobi`.
- `engine/servo/ports/servoshell/build.rs` — added
  `cargo:rerun-if-changed` for `Cargo.toml`. Without it Cargo does not see a
  change to the metadata table, so the new strings did not reach the
  executable on an incremental build. This was seen: the first rebuild kept
  "ServoShell".
- `scripts/package-windows.ps1` (new) — builds, copies
  `target\release\servoshell.exe` to `dist\Shinobi\Shinobi.exe`, copies
  `assets\shinobi.png` and `assets\shinobi.ico`, can copy the GStreamer
  runtime, and prints the Windows file properties.
- `README.md`, `docs/BUILDING.md` — name the script and say why the Cargo
  binary keeps the name `servoshell`.

Backups: `shinobi-browser/backups/exe-identity-20261211/` (the three files and
the two documents), and `shinobi-browser/backups/dist-exe-20261211-173521/`
(the executable that was replaced).

## Result (seen)

`./mach check` passed (warnings only, all older than this change).

`scripts/package-windows.ps1 -TargetDir D:/Development/servo/target` ended with
exit 0. The properties of the new `dist\Shinobi\Shinobi.exe`:

| field | value |
|---|---|
| FileDescription | Shinobi Browser |
| ProductName | Shinobi Browser |
| OriginalFilename | Shinobi.exe |
| FileVersion | 0.9.0 |
| LegalCopyright | (c) 2026 The Shinobi Browser Authors |

Size 152,304,128 bytes. The old file said "ServoShell" in all three name
fields, so the change is seen.

Started with the package launcher: process name `Shinobi`, window title
`Shinobi Browser - a quiet web, built in Rust on Servo`. The session file
holds `https://shinobi-browser.pages.dev/`, so the home page loaded.

The GStreamer copy path was tested on a temporary folder with `-SkipBuild
-DistDir <temp> -GStreamerRoot D:/Development/servo/target/dependencies/gstreamer/1.0/msvc_X86_64`.
The copy gave 122 core DLLs, 233 plugin DLLs, the plugin scanner, `share\gstreamer-1.0`
and both assets. The temporary folder was removed.

## Read out of the packaged exe

Both resources come from `dist\Shinobi\Shinobi.exe` itself, not from the
source files. The exe is the 17:42 build of commit state above, 152,304,128
bytes.

Manifest, read with `mt.exe -inputresource:dist\Shinobi\Shinobi.exe;#1
-out:<file>` (Windows SDK 10.0.26100.0, x64):

```xml
<assembly xmlns="urn:schemas-microsoft-com:asm.v1" manifestVersion="1.0" ...>
  <assemblyIdentity type="win32" name="shinobi.Shinobi" version="0.9.0.0"></assemblyIdentity>
  <compatibility ...>
    <application>
      <supportedOS Id="{8e0f7a12-bfb3-4fe8-b9a5-48fd50a15a9a}"></supportedOS>
    </application>
  </compatibility>
  <asmv3:application>
    <asmv3:windowsSettings ...>
      <dpiAware>true/pm</dpiAware>
      <dpiAwareness>PerMonitorV2</dpiAwareness>
    </asmv3:windowsSettings>
  </asmv3:application>
</assembly>
```

Version resource, read with `(Get-Item <exe>).VersionInfo`:

```
FileDescription    = Shinobi Browser
ProductName        = Shinobi Browser
OriginalFilename   = Shinobi.exe
CompanyName        = Shinobi Browser
InternalName       = Shinobi
LegalCopyright     = (c) 2026 The Shinobi Browser Authors
FileVersion        = 0.9.0
ProductVersion     = 0.9.0
```

`CompanyName` and `InternalName` were empty in the first build. They are now
set in `[package.metadata.winresource]`, and the values above come from the
rebuilt exe.

Recheck after the rebuild at 17:42: the packaged exe was replaced (the old one
is in `backups/dist-exe-20261211-174237/`), `mt.exe` gave the same
`shinobi.Shinobi` identity, and the version resource gave the fields above.

## Final package run, 17:54

One run of `scripts/package-windows.ps1 -TargetDir D:/Development/servo/target
-GStreamerRoot D:/Development/servo/target/dependencies/gstreamer/1.0/msvc_X86_64`
did all steps and ended with exit 0: build (nothing to recompile), copy of the
exe, copy of the assets, copy of the GStreamer runtime, removal of the old
`gst-registry.bin`, and the property printout.

The package now holds 163 DLLs next to the exe, 122 in `bin`, and 233 plugins.
The old exe is in `backups/dist-exe-20261211-175454/`.

The packaged exe, read back with `mt.exe` and `VersionInfo`, gives
`name="shinobi.Shinobi"`, `FileDescription`/`ProductName` = Shinobi Browser,
`OriginalFilename` = Shinobi.exe.

Start check: process name `Shinobi`; the window title moved through the
address and then the page title
`Shinobi Browser - a quiet web, built in Rust on Servo`. The start log had no
`Failed to load plugin` lines this time.

## Notes

- Without `-TargetDir`, the script reads `CARGO_TARGET_DIR`, then
  `engine\servo\target`. The GStreamer dependencies live in
  `D:\Development\servo\target\dependencies`, so on this machine the script
  needs `-TargetDir D:/Development/servo/target`. The script warns when the
  target folder has no GStreamer dependencies.
- `©` in the copyright field came out as `c`, so the field now uses plain
  ASCII.
- Verified: the manifest name and the version fields, read out of the exe
  itself (see the section above), on the 17:37 and the 17:42 builds.
- Seen: the exe from `dist\Shinobi` started with the package launcher and kept
  the window title `Shinobi Browser - a quiet web, built in Rust on Servo` for
  60 seconds.
- Not verified: the drawn window. A person must look at the window and at
  right-click → Properties.
- The installer and code signing are not part of this change.
