# swift-semver

Semantic Versioning for Swift: parse, compare and bump versions exactly as SemVer 2.0.0 defines them, and match them against version ranges in the npm and Cargo styles. No dependencies. Works on macOS, iOS and Linux.

Status: early development. See `ROADMAP.md` and `STATUS.md`. License: MIT.

## API guide

### Parsing

```swift
import SemVer

let v = Version.parse("1.2.3")!           // major 1, minor 2, patch 3
let pre = Version.parse("1.2.3-rc.1")!   // prerelease ["rc","1"]
let loose = Version.parse("v1.2.3", options: .loose)
```

`Version.parse` returns `nil` for invalid input (never throws). Use `Version.parseThrowing` if you want the error.

### Comparison

```swift
let a = Version.parse("1.2.3")!
let b = Version.parse("1.2.10")!
a.comparePrecedence(b)   // -1 (a < b)
```

### Bumps

```swift
let v = Version.parse("1.2.3")!
v.bumpMajor()              // 2.0.0
v.bumpMinor()              // 1.3.0
v.bumpPatch()              // 1.2.4
v.increment("prepatch")    // 1.2.4-0
```

### npm-style ranges (node-semver semantics)

```swift
let r = Range("^1.2.3")!
r.test(Version.parse("1.2.9")!)   // true
r.test(Version.parse("2.0.0")!)   // false
```

### Cargo-style requirements

```swift
let c = CargoRequirement.parse("^1.2.3")!
c.matches(Version.parse("1.9.0")!) // true
```

### Sorting and resolution helpers

```swift
let versions = ["1.0.0", "1.2.0", "1.1.0"].compactMap { Version.parse($0) }
VersionList.sort(versions)          // [1.0.0, 1.1.0, 1.2.0]
VersionList.unique(versions)        // deduped, sorted
let best = RangeResolver.maxSatisfying(versions, range: Range(">=1.0.0 <1.2.0")!)  // 1.1.0
```

### Version range simplification

```swift
RangeResolver.simplifyRange(versions, range: Range("1.0.0 || 1.0.1 || 1.0.2")!)
```

Returns the simplified range string, matching node-semver's `simplifyRange`.
