# Status

- **Current milestone:** M0 (skeleton and CI)
- **Last done:** M0 deliverables built and green locally (2026-12-03).
- **Next step:** confirm CI is green on `main` for the M0 push, then start M1.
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

- 2026-12-03: M0 built locally — library, harness, fixtures, check.sh, CI workflow;
  `check.sh` green. Pushed; awaiting CI on `main`.
- 2026-12-03: repository set up with README, AGENTS, ROADMAP and STATUS.
