# Contributing to Shinobi

Thanks for your interest in Shinobi!

## Before contributing

- Check existing issues before opening a new one.
- For large changes, open an issue first to discuss the approach.
- Keep changes focused and document user-visible behavior.
- Do not add telemetry, tracking, or network behavior without explicit discussion and documentation.

## Local checks

```powershell
cargo fmt --all -- --check
cargo build
cargo test
cargo clippy --all-targets --all-features -- -D warnings
```

## Pull requests

Include a concise summary, motivation, testing performed, and any screenshots for UI changes. Do not submit secrets, personal data, or copyrighted assets without permission.
