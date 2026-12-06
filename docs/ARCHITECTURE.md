# Architecture notes

This document will evolve as the Servo integration is validated.

## Intended boundaries

- `src/main.rs`: application entry point
- `src/app/`: application lifecycle and top-level state (to be added)
- `src/browser/`: browser-engine adapter and navigation state (to be added)
- `src/ui/`: desktop interface (to be added)
- `src/settings/`: persisted preferences (to be added)
- `src/privacy/`: privacy controls and permission policy (to be added)

## Design constraints

1. Keep the browser UI separate from the engine adapter.
2. Avoid unnecessary background work and dependencies.
3. Make permissions and network behavior visible and testable.
4. Measure resource usage instead of making unverified "lightweight" claims.
5. Track third-party licenses and notices before distributing builds.
