# Status

- **Current milestone:** M2 (npm ranges)
- **Last done:** M1 (versions) complete — all valid, invalid, comparison,
  equality and increment fixtures pass. Added the `MAX_SAFE_INTEGER` cap on
  major/minor/patch so the three "too big" invalid cases pass.
- **Next step:** M2 — port node-semver's range machinery (Comparator, Range,
  satisfies/gt/lt/intersects) and wire the range fixtures into the harness.
- **Blocked on:** nothing.

## M1 state (done)

- `Sources/SemVer/`: `BigInt` (arbitrary-precision), `Version` (parse strict/loose,
  precedence, Comparable/Hashable/Codable, `MAX_SAFE_INTEGER` cap),
  `VersionIncrement` (bump/truncate/increment).
- `scripts/check.sh`: `swift build --build-tests` + `swift test`.
- `.github/workflows/ci.yml`: runs `check.sh` on `ubuntu-latest` and `macos-latest`.
- `Tests/Conformance/expected-failures.txt`: 1981 listed failures (all range M2/M3).
  List only shrinks.
- Local: `check.sh` passes; 2241 conformance cases, 1981 expected, 260 passing.

## M2 state

- Not started. Plan: port `Comparator`, `Range`, `satisfies`, `gt`, `lt`,
  `intersects` from node-semver (scratch copy at the external drive). Wire the
  range fixtures (range-parse, range-include/exclude, range-intersection,
  comparator-intersection, version-gt/lt-range, version-not-gt/lt-range) into
  `Conformance.evaluate`.

## Needs the Maintainer

- Nothing yet.

## Log

- 2026-12-04: M1 done — `MAX_SAFE_INTEGER` cap on numeric parts; all 3 "too big"
  invalid cases pass (260 passing / 1981 expected, all range). Pushed c88e296.
- 2026-12-03: M1 increment — fixed prerelease identifier guard (empty string = absent);
  all 83 increment cases now pass (257 passing / 1984 expected). Pushed 8df722b; awaiting CI.
- 2026-12-03: M1 increment — `increment` matches node-semver `inc()`; 73 increment
  cases now pass (247 passing / 1994 expected). Pushed 3d1e81b; awaiting CI.
- 2026-12-03: M0 done — CI green on `main` (ubuntu-latest + macos-latest, run 47226418080).
- 2026-12-03: M0 built locally — library, harness, fixtures, check.sh, CI workflow;
  `check.sh` green. Pushed; awaiting CI on `main`.
- 2026-12-03: repository set up with README, AGENTS, ROADMAP and STATUS.
