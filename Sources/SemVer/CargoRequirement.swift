import Foundation

/// Comparison operators recognized by a Cargo version requirement comparator.
public enum CargoComparatorOp: Sendable, Hashable {
    case exact      // `=`
    case greater    // `>`
    case greaterEq  // `>=`
    case less       // `<`
    case lessEq     // `<=`
    case tilde      // `~`
    case caret      // `^`
    case wildcard   // `*`
}

public struct CargoComparator: Sendable, Hashable {
    public var op: CargoComparatorOp
    public var major: BigInt
    public var minor: BigInt?
    public var patch: BigInt?
    public var prerelease: String

    public init(op: CargoComparatorOp, major: BigInt, minor: BigInt? = nil,
                patch: BigInt? = nil, prerelease: String = "") {
        self.op = op
        self.major = major
        self.minor = minor
        self.patch = patch
        self.prerelease = prerelease
    }

    public var description: String {
        let opStr: String
        switch op {
        case .exact: opStr = "="
        case .greater: opStr = ">"
        case .greaterEq: opStr = ">="
        case .less: opStr = "<"
        case .lessEq: opStr = "<="
        case .tilde: opStr = "~"
        case .caret: opStr = "^"
        case .wildcard: opStr = ""
        }
        var out = opStr + major.description
        if let minor = minor {
            out += "." + minor.description
            if let patch = patch {
                out += "." + patch.description
                if !prerelease.isEmpty {
                    out += "-" + prerelease
                }
            } else if op == .wildcard {
                out += ".*"
            }
        } else if op == .wildcard {
            out += ".*"
        }
        return out
    }
}

public struct CargoRequirement: Sendable, Hashable {
    public var comparators: [CargoComparator]

    public init(comparators: [CargoComparator]) {
        self.comparators = comparators
    }

    public static let star = CargoRequirement(comparators: [])

    public var isStar: Bool { comparators.isEmpty }

    public var description: String {
        if comparators.isEmpty { return "*" }
        return comparators.map { $0.description }.joined(separator: ", ")
    }

    public static func parse(_ text: String) -> CargoRequirement? {
        return CargoRequirementParser.parse(text)
    }

    public static func parseThrowing(_ text: String) throws -> CargoRequirement {
        guard let r = parse(text) else {
            throw CargoRequirementError.invalidRequirement(text)
        }
        return r
    }

    public func matches(_ version: Version) -> Bool {
        for comparator in comparators {
            if !matchesImpl(comparator, version: version) { return false }
        }
        if version.prerelease.isEmpty { return true }
        for comparator in comparators {
            if preIsCompatible(comparator, version: version) { return true }
        }
        return false
    }

    private func matchesImpl(_ cmp: CargoComparator, version: Version) -> Bool {
        switch cmp.op {
        case .exact, .wildcard:
            return matchesExact(cmp, version: version)
        case .greater:
            return matchesGreater(cmp, version: version)
        case .greaterEq:
            return matchesExact(cmp, version: version) || matchesGreater(cmp, version: version)
        case .less:
            return matchesLess(cmp, version: version)
        case .lessEq:
            return matchesExact(cmp, version: version) || matchesLess(cmp, version: version)
        case .tilde:
            return matchesTilde(cmp, version: version)
        case .caret:
            return matchesCaret(cmp, version: version)
        }
    }

    private func matchesExact(_ cmp: CargoComparator, version: Version) -> Bool {
        if version.major != cmp.major { return false }
        if let minor = cmp.minor, version.minor.compare(minor) != 0 { return false }
        if let patch = cmp.patch, version.patch != patch { return false }
        return ComparePrerelease.idsEqualTo(version.prerelease, cmp.prerelease)
    }

    private func matchesGreater(_ cmp: CargoComparator, version: Version) -> Bool {
        if version.major != cmp.major {
            return version.major.compare(cmp.major) > 0
        }
        if let minor = cmp.minor {
            if version.minor.compare(minor) != 0 {
                return version.minor.compare(minor) > 0
            }
        }
        if let patch = cmp.patch {
            if version.patch != patch {
                return version.patch.compare(patch) > 0
            }
            return ComparePrerelease.compare(version.prerelease, cmp.prerelease) > 0
        }
        return false
    }

    private func matchesLess(_ cmp: CargoComparator, version: Version) -> Bool {
        if version.major != cmp.major {
            return version.major.compare(cmp.major) < 0
        }
        if let minor = cmp.minor {
            if version.minor.compare(minor) != 0 {
                return version.minor.compare(minor) < 0
            }
        }
        if let patch = cmp.patch {
            if version.patch != patch {
                return version.patch.compare(patch) < 0
            }
            return ComparePrerelease.compare(version.prerelease, cmp.prerelease) < 0
        }
        return false
    }

    private func matchesTilde(_ cmp: CargoComparator, version: Version) -> Bool {
        if version.major != cmp.major { return false }
        if let minor = cmp.minor, version.minor.compare(minor) != 0 { return false }
        if let patch = cmp.patch {
            if version.patch != patch {
                return version.patch.compare(patch) > 0
            }
            return ComparePrerelease.compare(version.prerelease, cmp.prerelease) >= 0
        }
        return true
    }

    private func matchesCaret(_ cmp: CargoComparator, version: Version) -> Bool {
        if version.major != cmp.major { return false }
        guard let minor = cmp.minor else { return true }
        guard let patch = cmp.patch else {
            if cmp.major.compare(BigInt(0)) > 0 {
                return version.minor.compare(minor) >= 0
            } else {
                return version.minor == minor
            }
        }
        if cmp.major.compare(BigInt(0)) > 0 {
            if version.minor.compare(minor) != 0 {
                return version.minor.compare(minor) > 0
            } else if version.patch != patch {
                return version.patch.compare(patch) > 0
            }
        } else if minor.compare(BigInt(0)) > 0 {
            if version.minor.compare(minor) != 0 {
                return false
            } else if version.patch != patch {
                return version.patch.compare(patch) > 0
            }
        } else if version.minor.compare(minor) != 0 || version.patch != patch {
            return false
        }
        return ComparePrerelease.compare(version.prerelease, cmp.prerelease) >= 0
    }

    private func preIsCompatible(_ cmp: CargoComparator, version: Version) -> Bool {
        cmp.major == version.major
            && cmp.minor == Optional(version.minor)
            && cmp.patch == Optional(version.patch)
            && !cmp.prerelease.isEmpty
    }
}

public enum CargoRequirementError: Error, Sendable, CustomStringConvertible {
    case invalidRequirement(String)

    public var description: String {
        switch self {
        case .invalidRequirement(let t): return "invalid cargo requirement: \(t)"
        }
    }
}

/// Compare a prerelease [String] version's identifiers against a dot-joined string.
enum ComparePrerelease {
    static func compare(_ versionIds: [String], _ cmpPreString: String) -> Int {
        let cmpIds = cmpPreString.isEmpty ? [] : cmpPreString.split(separator: ".", omittingEmptySubsequences: false).map(String.init)
        return compareIds(versionIds, cmpIds)
    }

    static func idsEqualTo(_ versionIds: [String], _ cmpPreString: String) -> Bool {
        let cmpIds = cmpPreString.isEmpty ? [] : cmpPreString.split(separator: ".", omittingEmptySubsequences: false).map(String.init)
        if versionIds.count != cmpIds.count { return false }
        for i in 0..<versionIds.count {
            if versionIds[i] != cmpIds[i] { return false }
        }
        return true
    }

    static func compareIds(_ a: [String], _ b: [String]) -> Int {
        if a.isEmpty && b.isEmpty { return 0 }
        if a.isEmpty { return 1 }
        if b.isEmpty { return -1 }
        let n = min(a.count, b.count)
        for i in 0..<n {
            let x = a[i], y = b[i]
            let xNum = isNumericIdentifier(x), yNum = isNumericIdentifier(y)
            if xNum && yNum {
                let cx = BigInt(decimalString: x)!, cy = BigInt(decimalString: y)!
                let c = cx.compare(cy)
                if c != 0 { return c }
            } else if xNum && !yNum {
                return -1
            } else if !xNum && yNum {
                return 1
            } else {
                if x != y { return x < y ? -1 : 1 }
            }
        }
        if a.count != b.count { return a.count < b.count ? -1 : 1 }
        return 0
    }
}

enum CargoRequirementParser {
    static func parse(_ text: String) -> CargoRequirement? {
        var rest = Substring(text.trimmingCharacters(in: .whitespacesAndNewlines))
        if rest.isEmpty { return nil }

        var comparators: [CargoComparator] = []
        while !rest.isEmpty {
            // Skip commas and spaces
            while let ch = rest.first, ch == "," || ch == " " || ch == "\t" || ch == "\n" || ch == "\r" {
                rest = rest.dropFirst()
            }
            if rest.isEmpty {
                return nil
            }
            // Handle STAR alone
            var trimmed = rest
            while let ch = trimmed.first, ch == " " || ch == "\t" {
                trimmed = trimmed.dropFirst()
            }
            if trimmed == "*" {
                return CargoRequirement(comparators: [])
            }
            var scanner = rest
            guard let c = parseComparator(&scanner) else { return nil }
            comparators.append(c)
            rest = scanner
            while let ch = rest.first, ch == " " || ch == "\t" {
                rest = rest.dropFirst()
            }
            if rest.isEmpty { break }
            if rest.first == "," {
                rest = rest.dropFirst()
                var r2 = Substring(rest)
                while let ch = r2.first, ch == " " || ch == "\t" || ch == "\n" || ch == "\r" {
                    r2 = r2.dropFirst()
                }
                if r2.isEmpty { return nil }
                continue
            }
            return nil
        }
        if comparators.isEmpty {
            return CargoRequirement(comparators: [])
        }
        return CargoRequirement(comparators: comparators)
    }

    private static func parseComparator(_ scanner: inout Substring) -> CargoComparator? {
        var s = scanner
        var op: CargoComparatorOp

        // Leading operator
        if s.hasPrefix(">=") { op = .greaterEq; s = s.dropFirst(2) }
        else if s.hasPrefix("<=") { op = .lessEq; s = s.dropFirst(2) }
        else if s.hasPrefix(">") { op = .greater; s = s.dropFirst() }
        else if s.hasPrefix("<") { op = .less; s = s.dropFirst() }
        else if s.hasPrefix("=") { op = .exact; s = s.dropFirst() }
        else if s.hasPrefix("~") { op = .tilde; s = s.dropFirst() }
        else if s.hasPrefix("^") { op = .caret; s = s.dropFirst() }
        else if s.hasPrefix("*") {
            return nil
        } else {
            op = .caret
        }

        // Optional spaces after operator
        while let ch = s.first, ch == " " || ch == "\t" {
            s = s.dropFirst()
        }

        // Parse major (including wildcard major like "*"? not supported)
        guard let (major, afterMajor) = parseDigits(&s) else { return nil }
        s = afterMajor

        if s.hasPrefix(".*") {
            // "X.*" -> wildcard with major only
            s = s.dropFirst(2)
            // Tolerate a further wildcard segment, e.g. "X.*.*" (crate maps it to "X.*")
            if s.hasPrefix(".*") { s = s.dropFirst(2) }
            if !s.isEmpty && s.first != "," { return nil }
            scanner = s
            return CargoComparator(op: .wildcard, major: major, minor: nil, patch: nil)
        }

        if s.hasPrefix(".") {
            s = s.dropFirst()
            if s.hasPrefix("*") {
                // "X.*" handled; "X.+" or "X.Y..." not supported
                return nil
            }
            guard let (minor, afterMinor) = parseDigits(&s) else { return nil }
            s = afterMinor

            if s.hasPrefix(".*") {
                // "X.Y.*"
                s = s.dropFirst(2)
                if !s.isEmpty && s.first != "," { return nil }
                scanner = s
                return CargoComparator(op: .wildcard, major: major, minor: minor, patch: nil)
            }

            if s.hasPrefix(".") {
                s = s.dropFirst()
                // patch or prerelease
                if s.hasPrefix("*") { return nil }
                guard let (patch, afterPatch) = parseDigits(&s) else { return nil }
                s = afterPatch

                // Prerelease
                var prerelease = ""
                if s.hasPrefix("-") {
                    s = s.dropFirst()
                    guard let (pre, afterPre) = parsePrerelease(&s) else { return nil }
                    prerelease = pre
                    s = afterPre
                }
                // Build metadata is accepted but ignored (Cargo semantics).
                if s.hasPrefix("+") {
                    s = s.dropFirst()
                    while let ch = s.first, ch != "," && ch != " " && ch != "\t" && ch != "\n" && ch != "\r" {
                        s = s.dropFirst()
                    }
                }
                if !s.isEmpty && s.first != "," { return nil }
                scanner = s
                return CargoComparator(op: op, major: major, minor: minor, patch: patch, prerelease: prerelease)
            } else {
                // "X.Y" no patch, no prerelease
                // (operator wildcard with minor handled above; here we allow normal ops)
                if !s.isEmpty && s.first != "," { return nil }
                scanner = s
                let op2 = (op == .wildcard) ? .wildcard : op
                return CargoComparator(op: op2, major: major, minor: minor, patch: nil)
            }
        } else {
            // "X" major only, or "X.*" handled, or wildcard just "X"
            if !s.isEmpty && s.first != "," { return nil }
            scanner = s
            let op2 = (op == .wildcard) ? .wildcard : op
            return CargoComparator(op: op2, major: major, minor: nil, patch: nil)
        }
    }

    private static func parseDigits(_ s: inout Substring) -> (BigInt, Substring)? {
        var digits = Substring()
        while let ch = s.first, ch.isNumber && ch.isASCII {
            digits.append(ch)
            s = s.dropFirst()
        }
        guard !digits.isEmpty else { return nil }
        guard let n = BigInt(decimalString: String(digits)) else { return nil }
        return (n, s)
    }

    /// Parses a prerelease string; stops at end-of-string or whitespace/comma/operator.
    private static func parsePrerelease(_ s: inout Substring) -> (String, Substring)? {
        var ids: [String] = []
        var current = Substring()
        while true {
            guard let ch = s.first else { break }
            if ch == "." {
                guard !current.isEmpty else { return nil }
                ids.append(String(current))
                current = Substring()
                s = s.dropFirst()
                continue
            }
            if ch == "," || ch == " " || ch == "\t" || ch == "\n" || ch == "\r" {
                break
            }
            if ch == "+" { return nil } // build metadata not allowed in comparators
            if !(ch.isLetter || ch.isNumber || ch == "-") {
                return nil
            }
            current.append(ch)
            s = s.dropFirst()
        }
        guard !current.isEmpty else { return nil }
        ids.append(String(current))
        return (ids.joined(separator: "."), s)
    }
}
