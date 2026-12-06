# Log

Older status lines, moved from `STATUS.md` when the repository moved to BITS-Freeware.

- 2026-12-05 M6: README API guide (verified by test), CHANGELOG.md, tag v0.1.0 pushed; CI green.
- 2026-12-05 M5: benchmark (1M parse ~2.85s, 100k ranges x 1k candidates ~0.12s), seeded fuzz test, quick mode in check.sh, docs/PERF.md.
- 2026-12-05 M4: Sort.swift (VersionList + RangeResolver); 12 unit tests (sort/rsort/dedup/unique/maxSatisfying/minSatisfying/simplifyRange).
- 2026-12-05 M3: cargo-semver fixtures (36 reqs / 86 match / 113 no-match, all passing); wildcard 'X.*.*' tolerated.
- 2026-12-05 M3: CargoRequirement matches() prerelease semantics fix + CargoMatchTests (26 checks, all passing).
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
