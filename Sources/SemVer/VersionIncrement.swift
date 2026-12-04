// VersionIncrement.swift
//
// Increment and truncate operations on `Version`, matching node-semver's
// `inc` and `truncate` exactly.

import Foundation

/// The `identifierBase` argument to `Version.increment`, mirroring the
/// JavaScript value node-semver passes to `inc`. It drives the numeric base
/// used when starting a new prerelease (`Number(identifierBase) ? 1 : 0`) and
/// the `identifierBase === false` guards.
public enum IdentifierBase: Sendable, Hashable {
    /// `null` / `undefined` (JavaScript `NaN` when coerced).
    case absent
    /// JavaScript `false`.
    case jsFalse
    /// A number (coerced with `Number`).
    case number(Int)
    /// A string (coerced with `Number`).
    case string(String)

    /// JavaScript `Number(identifierBase) ? 1 : 0` — the numeric base used when
    /// starting a new prerelease. Always 0 or 1.
    var baseValue: Int {
        switch self {
        case .absent: return 0
        case .jsFalse: return 0
        case .number(let n): return n != 0 ? 1 : 0
        case .string(let s): return Int(s) != 0 ? 1 : 0
        }
    }

    /// JavaScript `identifierBase === false`.
    var isFalse: Bool {
        if case .jsFalse = self { return true }
        return false
    }
}

extension Version {
    // MARK: - Increments

    /// The next major version: `MAJOR+1.0.0`, dropping prerelease and build.
    public func bumpMajor() -> Version {
        Version(major: major.adding(1), minor: BigInt(), patch: BigInt())
    }

    /// The next minor version: `MAJOR.MINOR+1.0`, dropping prerelease and build.
    public func bumpMinor() -> Version {
        Version(major: major, minor: minor.adding(1), patch: BigInt())
    }

    /// The next patch version: `MAJOR.MINOR.PATCH+1`, dropping prerelease and build.
    public func bumpPatch() -> Version {
        Version(major: major, minor: minor, patch: patch.adding(1))
    }

    /// The next prerelease of this version (the `pre` increment). If the version
    /// has a numeric prerelease identifier it is incremented; otherwise a `0`
    /// identifier is appended. If the version has no prerelease, `0` is added.
    /// Build metadata is dropped, matching node-semver's `inc`.
    public func bumpPrerelease(identifier: String? = nil,
                               identifierBase: IdentifierBase = .absent) -> Version {
        increment("pre", identifier: identifier, identifierBase: identifierBase)
            ?? self
    }

    /// Truncates the version to the given release type, dropping prerelease and
    /// build. `major` -> `M.0.0`, `minor` -> `M.m.0`, `patch` -> `M.m.p`.
    /// `prerelease`, `premajor`, `preminor`, `prepatch` return the version with
    /// build dropped (prerelease kept).
    public func truncate(_ type: String) -> Version? {
        switch type {
        case "major":
            return Version(major: major, minor: BigInt(), patch: BigInt())
        case "minor":
            return Version(major: major, minor: minor, patch: BigInt())
        case "patch":
            return Version(major: major, minor: minor, patch: patch)
        case "prerelease", "premajor", "preminor", "prepatch":
            return Version(major: major, minor: minor, patch: patch,
                           prerelease: prerelease)
        default:
            return nil
        }
    }

    /// The next version for the given increment type, matching node-semver's
    /// `inc` exactly. `identifier` starts a new prerelease identifier;
    /// `identifierBase` is the base for a numeric prerelease increment.
    /// Returns `nil` for an unknown type, an invalid identifier, or an
    /// increment that node-semver rejects (e.g. `release` on a non-prerelease,
    /// or `pre*` with no identifier and `identifierBase == false`).
    public func increment(_ type: String,
                          identifier: String? = nil,
                          identifierBase: IdentifierBase = .absent,
                          loose: Bool = false) -> Version? {
        var major = self.major
        var minor = self.minor
        var patch = self.patch
        var pre = self.prerelease

        // node-semver's `inc` guard for `pre*` releases. In JavaScript an
        // empty-string identifier is falsy, so `""` is treated as absent.
        if type.hasPrefix("pre") {
            let idPresent = identifier.map { !$0.isEmpty } ?? false
            if !idPresent && identifierBase.isFalse {
                return nil
            }
            if let id = identifier, !id.isEmpty {
                guard Self.isValidPrereleaseIdentifier(id, loose: loose) else {
                    return nil
                }
            }
        }

        switch type {
        case "premajor":
            pre = []
            patch = BigInt()
            minor = BigInt()
            major = major.adding(1)
            guard let r = Self.incPre(&major, &minor, &patch, &pre,
                                      identifier: identifier,
                                      identifierBase: identifierBase) else {
                return nil
            }
            return r

        case "preminor":
            pre = []
            patch = BigInt()
            minor = minor.adding(1)
            guard let r = Self.incPre(&major, &minor, &patch, &pre,
                                      identifier: identifier,
                                      identifierBase: identifierBase) else {
                return nil
            }
            return r

        case "prepatch":
            pre = []
            if pre.isEmpty { patch = patch.adding(1) }
            guard let r = Self.incPre(&major, &minor, &patch, &pre,
                                      identifier: identifier,
                                      identifierBase: identifierBase) else {
                return nil
            }
            return r

        case "prerelease":
            if pre.isEmpty { patch = patch.adding(1) }
            guard let r = Self.incPre(&major, &minor, &patch, &pre,
                                      identifier: identifier,
                                      identifierBase: identifierBase) else {
                return nil
            }
            return r

        case "release":
            if pre.isEmpty { return nil }
            pre = []
            return Version(major: major, minor: minor, patch: patch)

        case "major":
            if !minor.isZero || !patch.isZero || pre.isEmpty {
                major = major.adding(1)
            }
            minor = BigInt()
            patch = BigInt()
            pre = []
            return Version(major: major, minor: minor, patch: patch)

        case "minor":
            if !patch.isZero || pre.isEmpty {
                minor = minor.adding(1)
            }
            patch = BigInt()
            pre = []
            return Version(major: major, minor: minor, patch: patch)

        case "patch":
            if pre.isEmpty { patch = patch.adding(1) }
            pre = []
            return Version(major: major, minor: minor, patch: patch)

        case "pre":
            guard let r = Self.incPre(&major, &minor, &patch, &pre,
                                      identifier: identifier,
                                      identifierBase: identifierBase) else {
                return nil
            }
            return r

        default:
            return nil
        }
    }

    /// The `pre` branch of node-semver's `inc`, operating on the mutable
    /// version fields. Returns the resulting version, or `nil` if node-semver
    /// would throw (the "identifier already exists" case).
    private static func incPre(_ major: inout BigInt, _ minor: inout BigInt,
                               _ patch: inout BigInt, _ pre: inout [String],
                               identifier: String?,
                               identifierBase: IdentifierBase) -> Version? {
        // `const base = Number(identifierBase) ? 1 : 0` — always 0 or 1.
        let base = identifierBase.baseValue

        if pre.isEmpty {
            pre = [String(base)]
        } else {
            var i = pre.count - 1
            while i >= 0 {
                if isNumericIdentifier(pre[i]) {
                    pre[i] = BigInt(decimalString: pre[i])!.adding(1).description
                    i = -2
                }
                i -= 1
            }
            if i == -1 {
                // Didn't increment anything.
                if let id = identifier, !id.isEmpty,
                   id == pre.joined(separator: "."), identifierBase.isFalse {
                    return nil
                }
                pre.append(String(base))
            }
        }

        // In JavaScript `if (identifier)` is falsy for `""`, so an empty
        // identifier is treated as absent.
        if let id = identifier, !id.isEmpty {
            var newPre = [id, String(base)]
            if identifierBase.isFalse {
                newPre = [id]
            }
            if isPrereleaseIdentifier(pre, id) {
                // `const prereleaseBase = this.prerelease[identifier.split('.').length]`
                let idx = id.split(separator: ".").count
                let prereleaseBase = idx < pre.count ? pre[idx] : nil
                // `isNaN(prereleaseBase)` — true when the identifier at that
                // position is not numeric (or absent).
                if prereleaseBase.map(isNumericIdentifier) != true {
                    pre = newPre
                }
            } else {
                pre = newPre
            }
        }
        return Version(major: major, minor: minor, patch: patch, prerelease: pre)
    }

    /// node-semver's `isPrereleaseIdentifier(prerelease, identifier)`: true when
    /// the identifier's dot-separated parts are a prefix of the current
    /// prerelease identifiers (compared per SemVer 11.4).
    private static func isPrereleaseIdentifier(_ prerelease: [String], _ identifier: String) -> Bool {
        let ids = identifier.split(separator: ".", omittingEmptySubsequences: false).map(String.init)
        if ids.count > prerelease.count { return false }
        for i in 0..<ids.count {
            if compareIdentifiers(prerelease[i], ids[i]) != 0 { return false }
        }
        return true
    }

    /// True if `s` is a valid prerelease identifier string (a single
    /// dot-separated identifier list) under the given mode, matching
    /// node-semver's `-identifier` regex check.
    static func isValidPrereleaseIdentifier(_ s: String, loose: Bool) -> Bool {
        // The identifier must be non-empty and, with a leading `-`, form a
        // valid prerelease: one or more dot-separated identifiers, each a
        // numeric identifier (0 or no leading zero) or a non-numeric
        // identifier (digits then a letter/hyphen, then alphanumerics/hyphens).
        guard !s.isEmpty else { return false }
        for part in s.split(separator: ".", omittingEmptySubsequences: false) {
            if !isValidSingleIdentifier(String(part), loose: loose) {
                return false
            }
        }
        return true
    }

    /// True if `s` is a single valid prerelease identifier.
    private static func isValidSingleIdentifier(_ s: String, loose: Bool) -> Bool {
        guard !s.isEmpty else { return false }
        // Numeric identifier: "0" or a non-zero digit followed by digits.
        // Loose: any run of digits.
        if s.allSatisfy({ $0.isNumber && $0.isASCII }) {
            if loose { return true }
            return s == "0" || (s.first! != "0")
        }
        // Non-numeric identifier: zero or more digits, then a letter or hyphen,
        // then zero or more letters/digits/hyphens.
        var i = s.startIndex
        while i < s.endIndex, s[i].isNumber && s[i].isASCII { i = s.index(after: i) }
        guard i < s.endIndex else { return false } // all digits -> numeric
        let c = s[i]
        guard c.isLetter && c.isASCII || c == "-" else { return false }
        i = s.index(after: i)
        while i < s.endIndex {
            let d = s[i]
            guard (d.isLetter && d.isASCII) || (d.isNumber && d.isASCII) || d == "-" else {
                return false
            }
            i = s.index(after: i)
        }
        return true
    }
}

/// Compares two prerelease identifiers per SemVer 2.0.0 section 11.4.
/// Numeric identifiers compare numerically and rank below non-numeric ones.
func compareIdentifiers(_ a: String, _ b: String) -> Int {
    let aNum = isNumericIdentifier(a), bNum = isNumericIdentifier(b)
    if aNum && bNum {
        return BigInt(decimalString: a)!.compare(BigInt(decimalString: b)!)
    }
    if aNum && !bNum { return -1 }
    if !aNum && bNum { return 1 }
    if a != b { return a < b ? -1 : 1 }
    return 0
}
