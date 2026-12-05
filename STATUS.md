# Status

- **Current milestone:** M6 (documentation and 0.1.0) — done
- **Last done:** M2 done — all 2241 node-semver range fixtures pass (expected-failures.txt shrunk to empty). Bare operators rejected (COMPARATOR regex fix); loose prerelease-only ranges parse (bare `-` → `["-"]`); loose prerelease numeric ids numberified. (Comparator.test true for empty value);
  baseline 45 -> 24 (2217 passing). Range-exclude option parsing fix (baseline 24 -> 23, 2218 passing). Hyphen-range fix (1440 -> 45) before that.
- **Next step:** done — awaiting maintainer
- **Blocked on:** nothing.

## M1 state (done)

- `Sources/SemVer/`: `BigInt` (arbitrary-precision), `Version` (parse strict/loose,
  precedence, Comparable/Hashable/Codable, `MAX_SAFE_INTEGER` cap),
  `VersionIncrement` (bump/truncate/increment).
- `scripts/check.sh`: `swift build --build-tests` + `swift test`.
- `.github/workflows/ci.yml`: runs `check.sh` on `ubuntu-latest` and `macos-latest`.
- `Tests/Conformance/expected-failures.txt`: range failures only (list only
  shrinks; now 1440).
- Local: `check.sh` passes; 2241 conformance cases, 1440 expected, 801 passing.

## M2 state

- Range machinery ported: `Comparator`, `Range`, `RangeRe`, `RegexMatch`,
  `TrimComparatorWhitespace` (safe `charAt` accessor mirrors JS `undefined`
  out-of-bounds reads). `ParseOptions.includePrerelease` added; `Version`
  gained `>`, `<=`, `>=`.
- Nine range fixtures wired into `Conformance.evaluate`.
- `ConformanceTests.testRegenerateBaseline` (gated behind `SEMVER_REGENERATE=1`,
  path via `SEMVER_BASELINE_PATH`) re-derives the baseline and aborts if it
  would grow.
- Hyphen ranges: `hyphenReplace` reconstructs from/to from component groups
  (fM=0 fm=1 fp=2 fpr=3 | tM=10 tm=11 tp=12 tpr=13) because the Swift
  HYPHENRANGE inlines XRANGEPLAIN without node-semver's outer capture groups.
- Local: `check.sh` passes; 2241 conformance cases, 23 expected, 2218 passing.

## Needs the Maintainer
- Move the repository to BITS-Freeware (M6 done).

- Nothing yet.

## Log
- 2026-12-05 M6: README API guide (verified by test), CHANGELOG.md, tag v0.1.0 pushed; CI green.
- 2026-12-05 M5: benchmark (1M parse ~2.85s, 100k ranges x 1k candidates ~0.12s), seeded fuzz test, quick mode in check.sh, docs/PERF.md.
- 2026-12-05 M4: Sort.swift (VersionList + RangeResolver); 12 unit tests (sort/rsort/dedup/unique/maxSatisfying/minSatisfying/simplifyRange).
- 2026-12-05 M3: cargo-semver fixtures (36 reqs / 86 match / 113 no-match, all passing); wildcard 'X.*.*' tolerated.

- 2026-12-05 M3: CargoRequirement matches() prerelease semantics fix + CargoMatchTests (26 checks, all passing).

## M3 state (in progress)
- `CargoRequirement type: exact/greater/greaterEq/less/lessEq/tilde/caret/wildcard; comma-separated AND; build metadata ignored. Prerelease semantics match the crate (op precedence + per-comparator prerelease compatibility).
- `CargoMatchTests` (9 tests, 26 checks) covers every row of cargo's requirement tables: >, >=, <, <=, multiple, tilde, caret (incl. prerelease cases), wildcard.
- Fixed two bugs vs the crate: matches() used comparator-wise prerelease gate (should be ANY comparator); preIsCompatible ordering didn't handle empty-prerelease vertex semantics — caret semantics now implemented as crate (major>0 → major equal && version >= comparator-with-op-adjusted prerelease; zero-major special cases).

## Log

- 2026-12-04: M2 range-exclude option parsing fix — isTruthy mirrors JS truthiness; baseline 24 -> 23 (2218 passing). Pushed 9aa46af.
- 2026-12-04: M2 any-comparator fix — Comparator.test returns true for empty value; baseline 45 -> 24. Pushed.
- 2026-12-04: M2 hyphen-range fix — `hyphenReplace` reconstructs from/to from
  component groups; baseline 1440 -> 45. Pushed.
- 2026-12-04: M2 range machinery ported and wired (Comparator, Range, RangeRe,
  RegexMatch, TrimComparatorWhitespace); 541 range cases pass (baseline
  1981 -> 1440, 801 passing). Added regenerate test. Pushed e2a066a, 7f93f4c.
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
