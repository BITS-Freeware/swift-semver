# Status

- **Current milestone:** M1 (versions)
- **Last done:** M0 complete (2026-12-03): `check.sh` green locally and on CI (ubuntu + macos).
- **Next step:** M1 — full SemVer parse/serialize/precedence + node-semver valid, invalid,
  comparison, equality and increment fixtures passing.
- **Blocked on:** nothing.

## M0 state

- `Package.swift`: product `SemVer`, no dependencies.
- `Sources/SemVer/`: `BigInt` (arbitrary-precision), `Version` (parse strict/loose,
  precedence, Comparable/Hashable/Codable), `VersionIncrement` (bump/truncate/increment).
- `scripts/check.sh`: `swift build --build-tests` + `swift test`.
- `.github/workflows/ci.yml`: runs `check.sh` on `ubuntu-latest` and `macos-latest`.
- `Tests/SemVerTests/ConformanceTests.swift`: harness loads every node-semver case.
- `Tests/Conformance/expected-failures.txt`: 2067 listed failures (range M2/M3,
  prerelease inc M1, arbitrary-length numeric parts). List only shrinks.
- Local: `check.sh` passes; 2241 conformance cases, 2067 expected, 174 passing.

## Needs the Maintainer

- Nothing yet.

## Log

- 2026-12-03: M0 done — CI green on `main` (ubuntu-latest + macos-latest, run 47226418080).
- 2026-12-03: M0 built locally — library, harness, fixtures, check.sh, CI workflow;
  `check.sh` green. Pushed; awaiting CI on `main`.
- 2026-12-03: repository set up with README, AGENTS, ROADMAP and STATUS.
