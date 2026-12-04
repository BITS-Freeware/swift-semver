import Foundation

/// A single comparator: an operator and a version, as in `>=1.2.3`.
///
/// Ported from node-semver's `classes/comparator.js`. The empty comparator
/// (`""`) matches every version and is the "any" comparator.
public struct Comparator: Sendable {
    public let value: String
    public let op: String
    public let semver: Version
    public let loose: Bool

    /// The "any" comparator, which matches every version.
    public static let any = Comparator(value: "", op: "", semver: Version(major: 0, minor: 0, patch: 0), loose: false)

    /// Parses a comparator string.
    ///
    /// - Parameters:
    ///   - text: The comparator text (e.g. `>=1.2.3`).
    ///   - options: Parsing options; `loose` selects the loose comparator regex.
    /// - Returns: The parsed comparator, or `nil` if the text is not a valid comparator.
    public static func parse(_ text: String, options: ParseOptions = .strict) -> Comparator? {
        let loose = options.loose
        if text.isEmpty {
            return Comparator.any
        }
        let re = RangeRe.re(loose ? "COMPARATORLOOSE" : "COMPARATOR")
        guard let m = re.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              m.range.location != NSNotFound else {
            return nil
        }
        var op = m.group(1, in: text) ?? ""
        if op == "=" { op = "" }
        let ver = m.group(2, in: text)
        if ver == nil {
            return Comparator.any
        }
        guard let v = Version.parse(ver!, options: ParseOptions(loose: loose)) else {
            return nil
        }
        let value = op + v.description
        return Comparator(value: value, op: op, semver: v, loose: loose)
    }

    /// True if `version` satisfies this comparator.
    public func test(_ version: Version) -> Bool {
        // The any comparator (empty value) matches every version.
        if value.isEmpty { return true }
        switch op {
        case "":
            return version == semver
        case "!=":
            return version != semver
        case ">":
            return version > semver
        case ">=":
            return version >= semver
        case "<":
            return version < semver
        case "<=":
            return version <= semver
        default:
            return false
        }
    }

    /// True if this comparator and `other` have any version in common.
    public func intersects(_ other: Comparator, options: ParseOptions = .strict) -> Bool {
        if self.op == "" {
            if self.value == "" { return true }
            guard let r = Range(other.value, options: options),
                  let v = Version.parse(self.value, options: options) else { return false }
            return r.test(v)
        } else if other.op == "" {
            if other.value == "" { return true }
            guard let r = Range(self.value, options: options) else { return false }
            return r.test(other.semver)
        }

        let includePrerelease = options.includePrerelease
        // Special cases where nothing can possibly be lower.
        if includePrerelease && (self.value == "<0.0.0-0" || other.value == "<0.0.0-0") {
            return false
        }
        if !includePrerelease && (self.value.hasPrefix("<0.0.0") || other.value.hasPrefix("<0.0.0")) {
            return false
        }
        // Same direction increasing (> or >=).
        if self.op.hasPrefix(">") && other.op.hasPrefix(">") {
            return true
        }
        // Same direction decreasing (< or <=).
        if self.op.hasPrefix("<") && other.op.hasPrefix("<") {
            return true
        }
        // Same SemVer and both sides are inclusive (<= or >=).
        if self.semver == other.semver
            && self.op.contains("=") && other.op.contains("=") {
            return true
        }
        // Opposite directions less than.
        if self.semver < other.semver
            && self.op.hasPrefix(">") && other.op.hasPrefix("<") {
            return true
        }
        // Opposite directions greater than.
        if self.semver > other.semver
            && self.op.hasPrefix("<") && other.op.hasPrefix(">") {
            return true
        }
        return false
    }
}

extension Comparator: Hashable {
    public static func == (lhs: Comparator, rhs: Comparator) -> Bool {
        lhs.op == rhs.op && lhs.semver == rhs.semver
    }
    public func hash(into hasher: inout Hasher) {
        hasher.combine(op)
        hasher.combine(semver)
    }
}
