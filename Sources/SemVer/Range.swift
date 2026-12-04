import Foundation

/// A parsed npm/Cargo-style version range, ported from node-semver's
/// `classes/range.js`.
///
/// A range is a list of "sets" (split on `||`); each set is a list of
/// comparators (split on whitespace). A version satisfies the range when it
/// satisfies every comparator in at least one set.
public struct Range: Sendable {
    /// The original, whitespace-normalized range string.
    public let raw: String
    /// The parsed comparator sets.
    public let set: [[Comparator]]
    public let loose: Bool
    public let includePrerelease: Bool

    /// Parses `range` into a `Range`. Returns `nil` when the range is invalid
    /// (node-semver throws a `TypeError` here).
    public init?(_ range: String, options: ParseOptions = .strict) {
        let loose = options.loose
        let includePrerelease = options.includePrerelease

        // Reduce all whitespace so we do not rely on slow regexes.
        let normalized = range.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
        let raw = normalized

        // Split on ||, parse each part, drop empty comparator lists.
        let parts = raw.components(separatedBy: "||")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        var parsedSets: [[Comparator]] = []
        for part in parts {
            guard let comps = Range.parseRange(part, loose: loose, includePrerelease: includePrerelease) else {
                // A part that cannot be parsed at all is invalid.
                return nil
            }
            if !comps.isEmpty { parsedSets.append(comps) }
        }

        guard !parsedSets.isEmpty else { return nil }

        // If we have more than one set, throw out null sets (keep the first if
        // they are all null sets), and collapse to `*` if any set is `*`.
        var set = parsedSets
        if set.count > 1 {
            let first = set[0]
            set = set.filter { !Range.isNullSet($0[0]) }
            if set.isEmpty {
                set = [first]
            } else if set.count > 1 {
                for c in set {
                    if c.count == 1 && Range.isAny(c[0]) {
                        set = [c]
                        break
                    }
                }
            }
        }

        self.raw = raw
        self.set = set
        self.loose = loose
        self.includePrerelease = includePrerelease
    }

    /// The formatted range string (comparators joined, sets joined by `||`).
    public var formatted: String {
        var out = ""
        for (i, comps) in set.enumerated() {
            if i > 0 { out += "||" }
            for (k, comp) in comps.enumerated() {
                if k > 0 { out += " " }
                out += comp.value.trimmingCharacters(in: .whitespacesAndNewlines)
            }
        }
        return out
    }

    /// True when `version` satisfies this range.
    public func test(_ version: Version) -> Bool {
        for comps in set {
            if Range.testSet(comps, version, includePrerelease: includePrerelease) {
                return true
            }
        }
        return false
    }

    /// True when this range and `other` share at least one version.
    public func intersects(_ other: Range, options: ParseOptions = .strict) -> Bool {
        for thisComparators in set {
            guard Range.isSatisfiable(thisComparators, options: options) else { continue }
            for rangeComparators in other.set {
                guard Range.isSatisfiable(rangeComparators, options: options) else { continue }
                let allIntersect = thisComparators.allSatisfy { tc in
                    rangeComparators.allSatisfy { rc in
                        tc.intersects(rc, options: options)
                    }
                }
                if allIntersect { return true }
            }
        }
        return false
    }

    /// True when `version` is greater than every version in this range
    /// (node-semver's `gtr`).
    public func gtr(_ version: Version) -> Bool {
        Range.outside(version, self, hilo: ">")
    }

    /// True when `version` is less than every version in this range
    /// (node-semver's `ltr`).
    public func ltr(_ version: Version) -> Bool {
        Range.outside(version, self, hilo: "<")
    }
}

// MARK: - Parsing helpers

extension Range {
    static func isNullSet(_ c: Comparator) -> Bool { c.value == "<0.0.0-0" }
    static func isAny(_ c: Comparator) -> Bool { c.value == "" }

    /// Determines whether a set of comparators can be satisfied by some version.
    static func isSatisfiable(_ comparators: [Comparator], options: ParseOptions) -> Bool {
        var remaining = comparators
        guard var testComparator = remaining.popLast() else { return true }
        var result = true
        while result && !remaining.isEmpty {
            result = remaining.allSatisfy { testComparator.intersects($0, options: options) }
            guard let next = remaining.popLast() else { break }
            testComparator = next
        }
        return result
    }

    /// node-semver's `ranges/outside.js`: is `version` outside `range` on the
    /// given side (`">"` for gtr, `"<"` for ltr)?
    static func outside(_ version: Version, _ range: Range, hilo: String) -> Bool {
        let gtfn: (Version, Version) -> Bool
        let ltefn: (Version, Version) -> Bool
        let ltfn: (Version, Version) -> Bool
        let comp: String
        let ecomp: String
        switch hilo {
        case ">":
            gtfn = { $0 > $1 }
            ltefn = { $0 <= $1 }
            ltfn = { $0 < $1 }
            comp = ">"
            ecomp = ">="
        case "<":
            gtfn = { $0 < $1 }
            ltefn = { $0 >= $1 }
            ltfn = { $0 > $1 }
            comp = "<"
            ecomp = "<="
        default:
            return false
        }

        // If it satisfies the range it is not outside.
        if range.test(version) { return false }

        for comparators in range.set {
            var high: Comparator? = nil
            var low: Comparator? = nil
            for var comparator in comparators {
                if comparator.value == "" {
                    comparator = Comparator(value: ">=0.0.0", op: ">=",
                                             semver: Version(major: 0, minor: 0, patch: 0),
                                             loose: false)
                }
                if high == nil { high = comparator }
                if low == nil { low = comparator }
                if let h = high, gtfn(comparator.semver, h.semver) {
                    high = comparator
                } else if let l = low, ltfn(comparator.semver, l.semver) {
                    low = comparator
                }
            }
            guard let high = high, let low = low else { continue }

            // If the edge version comparator has an operator then our version
            // isn't outside it.
            if high.op == comp || high.op == ecomp { return false }

            // If the lowest version comparator has an operator and our version
            // is less than it then it isn't higher than the range.
            if (low.op.isEmpty || low.op == comp) && ltefn(version, low.semver) {
                return false
            } else if low.op == ecomp && ltfn(version, low.semver) {
                return false
            }
        }
        return true
    }

    /// Turns a single whitespace-separated range part into a list of
    /// comparators, applying hyphen, caret, tilde, x-range and star expansion.
    static func parseRange(_ range: String, loose: Bool, includePrerelease: Bool) -> [Comparator]? {
        // Strip build metadata so it cannot bleed into the version.
        var range = range.replacingOccurrences(of: RangeRe.buildStrip, with: "", options: .regularExpression)

        // `1.2.3 - 1.2.4` => `>=1.2.3 <=1.2.4`
        let hyphenRe = loose ? RangeRe.re("HYPHENRANGELOOSE") : RangeRe.re("HYPHENRANGE")
        range = regexReplace(range, regex: hyphenRe) { _, g in
            Range.hyphenReplace(g, includePrerelease: includePrerelease)
        }

        // `> 1.2.3 < 1.2.5` => `>1.2.3 <1.2.5`
        range = trimComparatorWhitespace(range)

        // `~ 1.2.3` => `~1.2.3`
        range = regexReplace(range, regex: RangeRe.re("TILDETRIM")) { _, g in
            (g[0] ?? "") + "~"
        }
        // `^ 1.2.3` => `^1.2.3`
        range = regexReplace(range, regex: RangeRe.re("CARETTRIM")) { _, g in
            (g[0] ?? "") + "^"
        }

        // Split into comparators, expand each, then re-split on whitespace.
        // `components(separatedBy:)` (unlike `split`) yields `[""]` for an
        // empty string, matching node-semver's `"".split(/\s+/)` → `[""]`,
        // so the any-range (`*`, `x`, ``) reduces to a single empty comparator.
        let rangeList = range
            .components(separatedBy: " ")
            .map { Range.parseComparator($0, loose: loose, includePrerelease: includePrerelease) }
            .joined(separator: " ")
            .components(separatedBy: " ")
            .map { Range.replaceGTE0($0, includePrerelease: includePrerelease) }

        var filtered = rangeList
        if loose {
            let compRe = RangeRe.re("COMPARATORLOOSE")
            filtered = rangeList.filter { comp in
                compRe.firstMatch(in: comp, range: NSRange(location: 0, length: (comp as NSString).length)) != nil
            }
        }

        // Build the comparator set, deduping by value and dropping `*` when
        // other comparators are present.
        var rangeMap: [String: Comparator] = [:]
        var order: [String] = []
        for comp in filtered {
            guard let c = Comparator.parse(comp, options: ParseOptions(loose: loose, includePrerelease: includePrerelease)) else {
                return nil
            }
            if Range.isNullSet(c) {
                return [c]
            }
            if rangeMap[c.value] == nil {
                rangeMap[c.value] = c
                order.append(c.value)
            }
        }
        if rangeMap.count > 1 { rangeMap[""] = nil }

        return order.compactMap { rangeMap[$0] }
    }

    /// Expands a single comparator token (x-range, tilde, caret, star).
    static func parseComparator(_ comp: String, loose: Bool, includePrerelease: Bool) -> String {
        var comp = comp.replacingOccurrences(of: RangeRe.buildStrip, with: "", options: .regularExpression)
        comp = Range.replaceCarets(comp, loose: loose, includePrerelease: includePrerelease)
        comp = Range.replaceTildes(comp, loose: loose, includePrerelease: includePrerelease)
        comp = Range.replaceXRanges(comp, loose: loose, includePrerelease: includePrerelease)
        comp = Range.replaceStars(comp)
        return comp
    }

    static func isX(_ id: String?) -> Bool {
        guard let id = id else { return true }
        return id.lowercased() == "x" || id == "*"
    }

    static func invalidXRangeOrder(_ M: String?, _ m: String?, _ p: String?) -> Bool {
        return (isX(M) && !isX(m)) || (isX(m) && p != nil && !isX(p))
    }

    // ~, ~> --> *
    static func replaceTildes(_ comp: String, loose: Bool, includePrerelease: Bool) -> String {
        return regexSplit(comp.trimmingCharacters(in: .whitespacesAndNewlines), regex: RangeRe.whitespace)
            .map { Range.replaceTilde($0, loose: loose, includePrerelease: includePrerelease) }
            .joined(separator: " ")
    }

    static func replaceTilde(_ comp: String, loose: Bool, includePrerelease: Bool) -> String {
        let r = loose ? RangeRe.re("TILDELOOSE") : RangeRe.re("TILDE")
        let z = includePrerelease ? "-0" : ""
        return regexReplace(comp, regex: r) { _, g in
            let M = g[0], m = g[1], p = g[2], pr = g[3]
            var ret: String
            if isX(M) {
                ret = ""
            } else if isX(m) {
                ret = ">=\(M!).0.0\(z) <\(Int(M!)! + 1).0.0-0"
            } else if isX(p) {
                ret = ">=\(M!).\(m!).0\(z) <\(M!).\(Int(m!)! + 1).0-0"
            } else if let pr = pr {
                ret = ">=\(M!).\(m!).\(p!)-\(pr) <\(M!).\(Int(m!)! + 1).0-0"
            } else {
                ret = ">=\(M!).\(m!).\(p!) <\(M!).\(Int(m!)! + 1).0-0"
            }
            return ret
        }
    }

    // ^ --> *
    static func replaceCarets(_ comp: String, loose: Bool, includePrerelease: Bool) -> String {
        return regexSplit(comp.trimmingCharacters(in: .whitespacesAndNewlines), regex: RangeRe.whitespace)
            .map { Range.replaceCaret($0, loose: loose, includePrerelease: includePrerelease) }
            .joined(separator: " ")
    }

    static func replaceCaret(_ comp: String, loose: Bool, includePrerelease: Bool) -> String {
        let r = loose ? RangeRe.re("CARETLOOSE") : RangeRe.re("CARET")
        let z = includePrerelease ? "-0" : ""
        return regexReplace(comp, regex: r) { _, g in
            let M = g[0], m = g[1], p = g[2], pr = g[3]
            var ret: String
            if isX(M) {
                ret = ""
            } else if isX(m) {
                ret = ">=\(M!).0.0\(z) <\(Int(M!)! + 1).0.0-0"
            } else if isX(p) {
                if M == "0" {
                    ret = ">=\(M!).\(m!).0\(z) <\(M!).\(Int(m!)! + 1).0-0"
                } else {
                    ret = ">=\(M!).\(m!).0\(z) <\(Int(M!)! + 1).0.0-0"
                }
            } else if let pr = pr {
                if M == "0" {
                    if m == "0" {
                        ret = ">=\(M!).\(m!).\(p!)-\(pr) <\(M!).\(m!).\(Int(p!)! + 1)-0"
                    } else {
                        ret = ">=\(M!).\(m!).\(p!)-\(pr) <\(M!).\(Int(m!)! + 1).0-0"
                    }
                } else {
                    ret = ">=\(M!).\(m!).\(p!)-\(pr) <\(Int(M!)! + 1).0.0-0"
                }
            } else {
                if M == "0" {
                    if m == "0" {
                        ret = ">=\(M!).\(m!).\(p!) <\(M!).\(m!).\(Int(p!)! + 1)-0"
                    } else {
                        ret = ">=\(M!).\(m!).\(p!) <\(M!).\(Int(m!)! + 1).0-0"
                    }
                } else {
                    ret = ">=\(M!).\(m!).\(p!) <\(Int(M!)! + 1).0.0-0"
                }
            }
            return ret
        }
    }

    static func replaceXRanges(_ comp: String, loose: Bool, includePrerelease: Bool) -> String {
        return regexSplit(comp, regex: RangeRe.whitespace)
            .map { Range.replaceXRange($0, loose: loose, includePrerelease: includePrerelease) }
            .joined(separator: " ")
    }

    static func replaceXRange(_ comp: String, loose: Bool, includePrerelease: Bool) -> String {
        let comp = comp.trimmingCharacters(in: .whitespacesAndNewlines)
        let r = loose ? RangeRe.re("XRANGELOOSE") : RangeRe.re("XRANGE")
        return regexReplace(comp, regex: r) { full, g in
            var ret = full
            var gtlt = g[0] ?? ""
            var M = g[1], m = g[2], p = g[3]
            if invalidXRangeOrder(M, m, p) { return comp }

            let xM = isX(M)
            let xm = xM || isX(m)
            let xp = xm || isX(p)
            let anyX = xp

            if gtlt == "=" && anyX { gtlt = "" }

            var pr = includePrerelease ? "-0" : ""

            if xM {
                if gtlt == ">" || gtlt == "<" {
                    ret = "<0.0.0-0"
                } else {
                    ret = "*"
                }
            } else if !gtlt.isEmpty && anyX {
                if xm { m = "0" }
                p = "0"
                if gtlt == ">" {
                    gtlt = ">="
                    if xm {
                        M = String(Int(M!)! + 1); m = "0"; p = "0"
                    } else {
                        m = String(Int(m!)! + 1); p = "0"
                    }
                } else if gtlt == "<=" {
                    gtlt = "<"
                    if xm {
                        M = String(Int(M!)! + 1)
                    } else {
                        m = String(Int(m!)! + 1)
                    }
                }
                if gtlt == "<" { pr = "-0" }
                ret = "\(gtlt)\(M!).\(m!).\(p!)\(pr)"
            } else if xm {
                ret = ">=\(M!).0.0\(pr) <\(Int(M!)! + 1).0.0-0"
            } else if xp {
                ret = ">=\(M!).\(m!).0\(pr) <\(M!).\(Int(m!)! + 1).0-0"
            }
            return ret
        }
    }

    static func replaceStars(_ comp: String) -> String {
        return comp.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: RangeRe.re("STAR").pattern, with: "", options: .regularExpression)
    }

    static func replaceGTE0(_ comp: String, includePrerelease: Bool) -> String {
        let name = includePrerelease ? "GTE0PRE" : "GTE0"
        return comp.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: RangeRe.re(name).pattern, with: "", options: .regularExpression)
    }

    // `1.2 - 3.4.5` => `>=1.2.0 <=3.4.5`, etc.
    static func hyphenReplace(_ g: [String?], includePrerelease: Bool) -> String {
        // The Swift HYPHENRANGE inlines XRANGEPLAIN without the outer capture
        // groups node-semver has, so there is no "full from" / "full to" group.
        // 0-based indices: fM=0 fm=1 fp=2 fpr=3 fb=9 | tM=10 tm=11 tp=12 tpr=13 tb=19
        let fM = g[0], fm = g[1], fp = g[2], fpr = g[3]
        let tM = g[10], tm = g[11], tp = g[12], tpr = g[13]
        let incPr = includePrerelease ? "-0" : ""

        // Reconstruct the full from/to strings from components.
        func full(_ M: String?, _ m: String?, _ p: String?, _ pr: String?) -> String {
            var s = "\(M ?? "0").\(m ?? "0").\(p ?? "0")"
            if let pr = pr { s += "-\(pr)" }
            return s
        }
        let from = full(fM, fm, fp, fpr)
        let to = full(tM, tm, tp, tpr)

        var fromStr: String
        if isX(fM) {
            fromStr = ""
        } else if isX(fm) {
            fromStr = ">=\(fM!).0.0\(incPr)"
        } else if isX(fp) {
            fromStr = ">=\(fM!).\(fm!).0\(incPr)"
        } else if fpr != nil {
            fromStr = ">=\(from)"
        } else {
            fromStr = ">=\(from)\(incPr)"
        }

        var toStr: String
        if isX(tM) {
            toStr = ""
        } else if isX(tm) {
            toStr = "<\(Int(tM!)! + 1).0.0-0"
        } else if isX(tp) {
            toStr = "<\(tM!).\(Int(tm!)! + 1).0-0"
        } else if tpr != nil {
            toStr = "<=\(tM!).\(tm!).\(tp!)-\(tpr!)"
        } else if includePrerelease {
            toStr = "<\(tM!).\(tm!).\(Int(tp!)! + 1)-0"
        } else {
            toStr = "<=\(to)"
        }

        return "\(fromStr) \(toStr)".trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // If ANY of the sets match ALL of its comparators, then pass.
    static func testSet(_ set: [Comparator], _ version: Version, includePrerelease: Bool) -> Bool {
        for c in set {
            if !c.test(version) { return false }
        }
        if !version.prerelease.isEmpty && !includePrerelease {
            for c in set {
                if c.semver == Comparator.any.semver { continue }
                if !c.semver.prerelease.isEmpty {
                    let allowed = c.semver
                    if allowed.major == version.major
                        && allowed.minor == version.minor
                        && allowed.patch == version.patch {
                        return true
                    }
                }
            }
            return false
        }
        return true
    }
}

extension Range: CustomStringConvertible {
    public var description: String { formatted }
}
