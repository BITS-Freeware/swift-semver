# Status

- **Current milestone:** M1 (versions)
- **Last done:** M1 increment — `Version.increment` now matches node-semver's `inc()`
  exactly (pre* guard, release/major/minor/patch, pre branch with identifierBase
  coercion); harness reads `identifierBase` by real type + options->identifier shift.
  All 83 increment cases now pass.
- **Next step:** M1 — keep shrinking `expected-failures.txt`: remaining 1984 failures
  are range (M2/M3), arbitrary-length numeric parts, and any residual version cases.
- **Blocked on:** nothing.

## M1 state

- `Sources/SemVer/`: `BigInt` (arbitrary-precision), `Version` (parse strict/loose,
  precedence, Comparable/Hashable/Codable), `VersionIncrement` (bump/truncate/increment).
- `increment` matches node-semver `inc()`: `IdentifierBase` enum (absent/false/number/
  string), build metadata dropped, `loose` flag for identifier validation. Empty-string
  identifier treated as absent (JS truthy check).
- `scripts/check.sh`: `swift build --build-tests` + `swift test`.
- `.github/workflows/ci.yml`: runs `check.sh` on `ubuntu-latest` and `macos-latest`.
- `Tests/Conformance/expected-failures.txt`: 1984 listed failures (range M2/M3,
  arbitrary-length numeric parts, residual version cases). List only shrinks.
- Local: `check.sh` passes; 2241 conformance cases, 1984 expected, 257 passing.

## Needs the Maintainer

- Nothing yet.

## Log

- 2026-12-03: M1 increment — fixed prerelease identifier guard (empty string = absent);
  all 83 increment cases now pass (257 passing / 1984 expected). Pushed 8df722b; awaiting CI.
- 2026-12-03: M1 increment — `increment` matches node-semver `inc()`; 73 increment
  cases now pass (247 passing / 1994 expected). Pushed 3d1e81b; awaiting CI.
- 2026-12-03: M0 done — CI green on `main` (ubuntu-latest + macos-latest, run 47226418080).
- 2026-12-03: M0 built locally — library, harness, fixtures, check.sh, CI workflow;
  `check.sh` green. Pushed; awaiting CI on `main`.
- 2026-12-03: repository set up with README, AGENTS, ROADMAP and STATUS.
