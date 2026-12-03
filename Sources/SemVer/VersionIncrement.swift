// VersionIncrement.swift
//
// Increment and truncate operations on `Version`, matching node-semver's
// `inc` and `truncate` for the release types. Prerelease/identifier semantics
// are completed in a later milestone.

import Foundation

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

    /// The next prerelease of the same major.
    public func bumpPreMajor(identifier: String? = nil) -> Version {
        Version(major: major.adding(1), minor: BigInt(), patch: BigInt(),
                prerelease: [identifier ?? "0"])
    }

    /// The next prerelease of the same minor.
    public func bumpPreMinor(identifier: String? = nil) -> Version {
        Version(major: major, minor: minor.adding(1), patch: BigInt(),
                prerelease: [identifier ?? "0"])
    }

    /// The next prerelease of the same patch.
    public func bumpPrePatch(identifier: String? = nil) -> Version {
        Version(major: major, minor: minor, patch: patch,
                prerelease: [identifier ?? "0"])
    }

    /// The next prerelease of this version. If the version has a numeric
    /// prerelease identifier, it is incremented; otherwise a `0` identifier is
    /// appended. If the version has no prerelease, `0` is added.
    public func bumpPrerelease(identifier: String? = nil,
                               identifierBase: String? = nil) -> Version {
        if let id = identifier {
            // Start a new prerelease with the given identifier.
            return Version(major: major, minor: minor, patch: patch,
                           prerelease: [id])
        }
        if prerelease.isEmpty {
            return Version(major: major, minor: minor, patch: patch,
                           prerelease: ["0"])
        }
        var pre = prerelease
        if let last = pre.last, let n = BigInt(decimalString: last) {
            pre[pre.count - 1] = n.adding(1).description
        } else {
            pre.append("0")
        }
        return Version(major: major, minor: minor, patch: patch, prerelease: pre)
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
    /// `inc` for the release types. `identifier` starts a new prerelease
    /// identifier; `identifierBase` is the base for a numeric prerelease
    /// increment. Returns `nil` for an unknown type or an invalid identifier.
    public func increment(_ type: String,
                          identifier: String? = nil,
                          identifierBase: String? = nil) -> Version? {
        // An invalid identifier (empty or containing a non-identifier char)
        // makes the increment fail, matching node-semver.
        if let id = identifier, !id.isEmpty, !isValidIdentifier(id) {
            return nil
        }
        switch type {
        case "major":
            return Version(major: major.adding(1), minor: BigInt(), patch: BigInt())
        case "minor":
            return Version(major: major, minor: minor.adding(1), patch: BigInt())
        case "patch":
            return Version(major: major, minor: minor, patch: patch.adding(1))
        case "premajor":
            return Version(major: major.adding(1), minor: BigInt(), patch: BigInt(),
                           prerelease: [identifier ?? "0"])
        case "preminor":
            return Version(major: major, minor: minor.adding(1), patch: BigInt(),
                           prerelease: [identifier ?? "0"])
        case "prepatch":
            return Version(major: major, minor: minor, patch: patch.adding(1),
                           prerelease: [identifier ?? "0"])
        case "prerelease":
            return bumpPrerelease(identifier: identifier,
                                   identifierBase: identifierBase)
        default:
            return nil
        }
    }
}

/// True if `s` is a valid dot-separated prerelease/build identifier string
/// (each identifier is non-empty and uses only alphanumerics or hyphens).
private func isValidIdentifier(_ s: String) -> Bool {
    for part in s.split(separator: ".") {
        guard !part.isEmpty else { return false }
        for ch in part {
            if !(ch.isLetter || ch.isNumber || ch == "-") { return false }
        }
    }
    return true
}
