#!/usr/bin/env node
'use strict'
// Convert node-semver's test fixtures (JS) into JSON under
// Tests/Conformance/node-semver/. Run from the repository root:
//   node scripts/convert-node-semver.mjs <path-to-node-semver-checkout>
// The checkout path is the only argument; the script never needs network access.

const fs = require('fs')
const path = require('path')

const srcRoot = process.argv[2]
if (!srcRoot) {
  console.error('usage: node scripts/convert-node-semver.mjs <node-semver-checkout>')
  process.exit(1)
}
const fixturesDir = path.join(srcRoot, 'test', 'fixtures')
const outDir = path.join(__dirname, '..', 'Tests', 'Conformance', 'node-semver')
fs.mkdirSync(outDir, { recursive: true })

// A fixture value may be a string, number, boolean, null, an array, or a
// non-JSON JS value (RegExp, object). Normalise the latter to a tagged string
// so the JSON stays valid and the harness can reason about it.
function norm(v) {
  if (v === null || v === undefined) return null
  if (typeof v === 'string' || typeof v === 'boolean') return v
  if (typeof v === 'number') return v
  if (v instanceof RegExp) return { __type: 'regexp', source: v.source, flags: v.flags }
  if (Array.isArray(v)) return v.map(norm)
  if (typeof v === 'object') {
    // A plain object whose values are all JSON-safe (boolean, number, string,
    // null) is kept as-is — e.g. { loose: true, includePrerelease: false }.
    // Anything else (a toString object, a function, etc.) is tagged.
    const keys = Object.keys(v)
    const allSimple = keys.every((k) => {
      const val = v[k]
      return (
        val === null ||
        val === undefined ||
        typeof val === 'string' ||
        typeof val === 'boolean' ||
        typeof val === 'number'
      )
    })
    if (allSimple) {
      const out = {}
      for (const k of keys) {
        if (v[k] === undefined) continue // { loose: undefined } ≡ {}
        out[k] = v[k]
      }
      return out
    }
    return { __type: 'object', toString: typeof v.toString === 'function' ? v.toString() : String(v) }
  }
  return String(v)
}

// Map of fixture file -> output JSON file name and a "kind" the harness uses to
// interpret the rows.
const specs = [
  ['valid-versions.js', 'valid-versions.json', 'valid'],
  ['invalid-versions.js', 'invalid-versions.json', 'invalid'],
  ['comparisons.js', 'comparisons.json', 'comparisons'],
  ['equality.js', 'equality.json', 'equality'],
  ['increments.js', 'increments.json', 'increments'],
  ['truncations.js', 'truncations.json', 'truncations'],
  ['range-parse.js', 'range-parse.json', 'range-parse'],
  ['range-include.js', 'range-include.json', 'range-include'],
  ['range-exclude.js', 'range-exclude.json', 'range-exclude'],
  ['range-intersection.js', 'range-intersection.json', 'range-intersection'],
  ['comparator-intersection.js', 'comparator-intersection.json', 'comparator-intersection'],
  ['version-gt-range.js', 'version-gt-range.json', 'version-gt-range'],
  ['version-lt-range.js', 'version-lt-range.json', 'version-lt-range'],
  ['version-not-gt-range.js', 'version-not-gt-range.json', 'version-not-gt-range'],
  ['version-not-lt-range.js', 'version-not-lt-range.json', 'version-not-lt-range'],
]

const summary = []
for (const [file, outName, kind] of specs) {
  const mod = require(path.join(fixturesDir, file))
  let rows
  if (Array.isArray(mod)) {
    rows = mod
  } else if (mod && typeof mod === 'object') {
    // range-parse.js exports { ranges, looseOverrides, prereleaseOverrides,
    // combinedOverrides } and the test expands them. Capture the raw shape.
    rows = mod
  } else {
    rows = [mod]
  }
  const json = {
    source: file,
    kind,
    rows: norm(rows),
  }
  const outPath = path.join(outDir, outName)
  fs.writeFileSync(outPath, JSON.stringify(json, null, 2) + '\n')
  const count = Array.isArray(rows) ? rows.length : Object.keys(rows).length
  summary.push(`${outName}: ${count} rows`)
  console.log(`wrote ${outName} (${count} rows)`)
}

console.log('\nDone. ' + summary.length + ' fixture files converted.')
