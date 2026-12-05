# Changelog

All notable changes to this project are documented here.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to Semantic Versioning.

## [0.1.0] - 2026-12-05

### Added
- `Version` parsing and comparison exactly per Semantic Versioning 2.0.0, including arbitrary-precision numeric parts, prerelease and build metadata.
- Bump helpers (`bumpMajor`, `bumpMinor`, `bumpPatch`, `increment`) with node-semver semantics.
- `Range` with npm-style (node-semver) semantics: `^`, `~`, caret/tilde ranges, `*`, wildcards, and full comparator sets.
- `CargoRequirement` with Cargo requirement semantics (caret/tilde/exact/range).
- Sorting and resolution helpers: `VersionList` (sort/rsort/dedup/unique) and `RangeResolver` (maxSatisfying/minSatisfying/simplifyRange).
- Seeded fuzz test and a benchmark (`Sources/Bench`) for performance tracking.
- Conformance suites against node-semver (2241 cases) and cargo-semver fixtures.
