import Foundation

/// Sort and deduplicate version lists.
public enum VersionList {
    /// Sorts ascending by precedence (node-semver's `sort`).
    public static func sort(_ versions: [Version]) -> [Version] {
        versions.sorted { $0.comparePrecedence($1) < 0 }
    }

    /// Sorts descending by precedence (node-semver's `rsort`).
    public static func rsort(_ versions: [Version]) -> [Version] {
        versions.sorted { $0.comparePrecedence($1) > 0 }
    }

    /// Removes duplicate versions, keeping the first occurrence, preserving order.
    public static func dedup(_ versions: [Version]) -> [Version] {
        var seen = Set<Version>()
        var out: [Version] = []
        for v in versions where seen.insert(v).inserted { out.append(v) }
        return out
    }

    /// Sorts and deduplicates.
    public static func unique(_ versions: [Version]) -> [Version] {
        dedup(sort(versions))
    }
}

/// Range-resolution helpers mirroring node-semver's `maxSatisfying`,
/// `minSatisfying` and `simplifyRange`.
public enum RangeResolver {
    /// Newest version in `versions` that `range` satisfies; nil when none does.
    public static func maxSatisfying(_ versions: [Version], range: Range) -> Version? {
        var best: Version? = nil
        for v in versions where range.test(v) {
            if best == nil || best!.comparePrecedence(v) < 0 { best = v }
        }
        return best
    }

    /// Oldest version in `versions` that `range` satisfies; nil when none does.
    public static func minSatisfying(_ versions: [Version], range: Range) -> Version? {
        var best: Version? = nil
        for v in versions where range.test(v) {
            if best == nil || best!.comparePrecedence(v) > 0 { best = v }
        }
        return best
    }

    /// Simplest range that covers exactly the versions in `versions` that
    /// `range` covers; returns the original range when it is already shorter.
    public static func simplifyRange(_ versions: [Version], range: Range) -> String {
        let v = VersionList.sort(versions)
        var set: [[Version]] = []  // each entry is [first, last?]
        var first: Version? = nil
        var prev: Version? = nil
        for version in v {
            if range.test(version) {
                if first == nil { first = version }
                prev = version
            } else {
                if let f = first { set.append([f, prev!]) }
                first = nil
                prev = nil
            }
        }
        if let f = first { set.append([f]) }

        var ranges: [String] = []
        for pair in set {
            let min = pair[0]
            let max = pair.count > 1 ? pair[1] : nil
            if let max = max {
                if min.comparePrecedence(max) == 0 {
                    ranges.append(min.description)
                } else if min.comparePrecedence(v[0]) == 0 {
                    ranges.append("<=" + max.description)
                } else {
                    ranges.append(min.description + " - " + max.description)
                }
            } else {
                if min.comparePrecedence(v[0]) == 0 { ranges.append("*") }
                else { ranges.append(">=" + min.description) }
            }
        }
        let simplified = ranges.joined(separator: " || ")
        return simplified.count < range.raw.count ? simplified : range.raw
    }
}
