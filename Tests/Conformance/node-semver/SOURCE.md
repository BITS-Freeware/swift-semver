# node-semver conformance fixtures

These JSON files are converted from the test fixtures of [node-semver](https://github.com/npm/node-semver)
(`test/fixtures/`).

- Upstream repository: `https://github.com/npm/node-semver`
- Upstream commit: `b37b033b585ad5e575afeccadb426ea41bc6cea4`
- License: ISC (Copyright (c) Isaac Z. Schlueter and Contributors)
- Conversion script: `scripts/convert-node-semver.cjs`

To redo the conversion, clone the repository at the commit above and run:

```
node scripts/convert-node-semver.cjs <path-to-node-semver-checkout>
```

The script resolves JS values (template strings, `MAX_SAFE_INTEGER`, regular
expressions, objects with `toString`) to concrete JSON so the Swift test harness
can load them directly.

## Files

| File | node-semver fixture | Row shape |
| --- | --- | --- |
| `valid-versions.json` | `valid-versions.js` | `[version, major, minor, patch, prerelease[], build[]]` |
| `invalid-versions.json` | `invalid-versions.js` | `[value, reason, opt]` |
| `comparisons.json` | `comparisons.js` | `[version1, version2]` — `version1 > version2` |
| `equality.json` | `equality.js` | `[version1, version2, loose]` — `version1 == version2` |
| `increments.json` | `increments.js` | `[version, inc, result, options, identifier, identifierBase]` |
| `truncations.json` | `truncations.js` | `[version, releaseType, result]` |
| `range-parse.json` | `range-parse.js` | `[range, canonicalResult, options]` (4 option variants per base row) |
| `range-include.json` | `range-include.js` | `[range, version, options]` — version is in range |
| `range-exclude.json` | `range-exclude.js` | `[range, version, options]` — version is not in range |
| `range-intersection.json` | `range-intersection.js` | `[r0, r1, expectedIntersection]` |
| `comparator-intersection.json` | `comparator-intersection.js` | `[c0, c1, expectedIntersection, includePrerelease]` |
| `version-gt-range.json` | `version-gt-range.js` | `[range, version, options]` — version > range |
| `version-lt-range.json` | `version-lt-range.js` | `[range, version, options]` — version < range |
| `version-not-gt-range.json` | `version-not-gt-range.js` | `[range, version, options]` — version not > range |
| `version-not-lt-range.json` | `version-not-lt-range.js` | `[range, version, options]` — version not < range |
