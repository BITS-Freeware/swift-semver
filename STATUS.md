# Status

- **Current milestone:** none. M0 to M6 are done, and `v0.1.0` is released.
- **Last done:** README API guide (verified by a test), `CHANGELOG.md`, and tag `v0.1.0` on a commit with CI green on Linux and macOS.
- **Next step:** none planned. Fixes and new versions follow `ROADMAP.md` and `CHANGELOG.md`.
- **Blocked on:** nothing.

## State

- SemVer 2.0.0 parsing (strict and loose), precedence, bumping, and `Codable`, with arbitrary-precision numeric parts capped like node-semver.
- npm ranges: all 2241 node-semver range fixtures pass, and `Tests/Conformance/expected-failures.txt` is empty.
- Cargo requirements: every case from the semver crate's tables passes.
- Sorting, `maxSatisfying`, `minSatisfying` and range simplification, with a seeded fuzz test.
- Benchmark numbers are in `docs/PERF.md`.

## Needs the Maintainer

- Nothing.

## Log

Older lines are in `docs/LOG.md`.

- 2026-12-05: M6 done. README API guide, `CHANGELOG.md`, tag `v0.1.0`; CI green.
- 2026-12-06: moved to BITS-Freeware/swift-semver.
