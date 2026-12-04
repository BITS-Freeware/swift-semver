# Status

- **Current milestone:** M2 (npm ranges)
- **Last done:** M2 hyphen-range fix — `hyphenReplace` now reconstructs
  from/to from component groups (Swift HYPHENRANGE inlines XRANGEPLAIN, so
  there is no full-match group). Baseline 1440 -> 45 (2196 passing).
- **Next step:** M2 — keep shrinking the 45 remaining range failures
  (range-parse 20, range-include 10, range-intersection 6,
  version-not-lt-range 5, range-exclude 4).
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
- Local: `check.sh` passes; 2241 conformance cases, 45 expected, 2196 passing.

## Needs the Maintainer

- Nothing yet.

## Log

- 2026-12-04: M2 hyphen-range fix — `hyphenReplace` reconstructs from/to from
  component groups; baseline 1440 -> 45 (2196 passing). Removed temp
  probe/diag tests. Pushed.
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
