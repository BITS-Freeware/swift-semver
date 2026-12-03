# Roadmap

Goal: `swift-semver` 0.1.0, a dependency-free Swift library (5.10+, macOS 13+, iOS 16+, Linux) that parses, compares and bumps versions exactly as Semantic Versioning 2.0.0 (semver.org) defines them, and parses and evaluates version ranges with the same results as npm's `node-semver` and Rust's Cargo.

Fixed choices: Swift Package Manager only; one library product, `SemVer`; no dependencies outside the Swift standard library and Foundation; MIT license; `scripts/check.sh` runs exactly what CI runs (`ubuntu-latest` and `macos-latest`, free on public repositories). Strict parsing is the default; a loose mode (leading `v` or `=`, surrounding spaces) is an option and never the default. Numeric parts are arbitrary length: a version with a part above `UInt64.max` still parses and compares correctly.

Oracles:
- The SemVer 2.0.0 specification: every rule and example in it, and the official regular expression's valid and invalid example lists, written into tests with the rule number in each test name.
- node-semver's test fixtures (github.com/npm/node-semver, `test/fixtures/`, ISC): valid and invalid versions, comparisons, equality, increments, range parsing, range inclusion and exclusion, `maxSatisfying`, `minSatisfying`, `minVersion`, intersects and subset. Converted once by a script in `scripts/` into JSON under `Tests/Conformance/node-semver/` with a `SOURCE.md` naming the upstream commit and license, and the script kept so the conversion can be redone.
- Cargo's version requirement rules (doc.rust-lang.org/cargo/reference/specifying-dependencies.html) and the test cases in the `semver` crate (github.com/dtolnay/semver, MIT or Apache-2.0), converted the same way.

## M0: Skeleton and CI
Package `SemVer`, `scripts/check.sh` (swift build, swift test), `.github/workflows/ci.yml` on `ubuntu-latest` and `macos-latest`, and the converted fixtures with their `SOURCE.md` files. A test harness that loads every case and runs it. Cases expected to fail for now are listed in `Tests/Conformance/expected-failures.txt`, one case and reason per line, never skipped silently; the harness fails if a listed case starts passing, so the list only ever shrinks.
Done when: `scripts/check.sh` passes locally and on CI.

## M1: Versions
`Version`: parse (strict and loose), serialize, precedence exactly as SemVer 2.0.0 section 11 defines it (build metadata ignored for precedence and kept for equality of the text), `Comparable`, `Hashable`, `Codable` (as the string), `Sendable`, and increments (major, minor, patch, premajor, preminor, prepatch, prerelease with an identifier and a base).
Done when: every SemVer specification test passes, and node-semver's valid, invalid, comparison, equality and increment fixtures pass.

## M2: npm ranges
Comparators, `||`, hyphen ranges, X-ranges and `*`, tilde and caret ranges, prerelease handling (a prerelease matches only when a comparator with the same major, minor and patch has a prerelease, with an option to include prereleases), and the range queries `satisfies`, `maxSatisfying`, `minSatisfying`, `minVersion`, `intersects`, `subset`, `gtr` and `ltr`.
Done when: every node-semver range fixture passes and `expected-failures.txt` is empty for them.

## M3: Cargo requirements
Cargo's requirement syntax (bare versions are caret requirements, `~`, `*`, comparison operators, comma-separated sets) and its prerelease rule, as a separate `CargoRequirement` type.
Done when: the converted `semver` crate cases pass, and unit tests cover every row of Cargo's requirement tables.

## M4: Sorting and resolution helpers
Sort and deduplicate version lists, pick the newest version that satisfies a range from a list of candidates, and describe a range back in its simplest form (the `simplifyRange` behaviour of node-semver).
Done when: unit tests cover each helper, and node-semver's simplify fixtures pass.

## M5: Performance and safety
A benchmark (parse 1,000,000 versions and evaluate 100,000 ranges against 1,000 versions; record the times in `docs/PERF.md`) with a quick mode in `scripts/check.sh`, and a seeded fuzz test that every input either parses or fails with an error, with configurable limits on input length.
Done when: the benchmark and the fuzz test run in `scripts/check.sh` and `docs/PERF.md` records the numbers.

## M6: Documentation and 0.1.0
README API guide with examples verified against the real API by a test, `CHANGELOG.md`, and tag `v0.1.0`.
Done when: the tag is pushed on a commit whose CI is green on both platforms. Then list "Move to BITS-Freeware" under Needs the Maintainer.
