import Foundation

/// Helpers for reading positional capture groups out of an `NSRegularExpression`
/// match, mirroring node-semver's `m[n]` indexing.
extension NSTextCheckingResult {
    /// The text of capture group `n` (1-based).
    ///
    /// Returns `nil` when the group did not participate in the match
    /// (node-semver's `m[n] === undefined`), and `""` when it participated but
    /// matched the empty string.
    func group(_ n: Int, in text: String) -> String? {
        guard n >= 1, n < numberOfRanges else { return nil }
        let r = range(at: n)
        if r.location == NSNotFound { return nil }
        return (text as NSString).substring(with: r)
    }
}

/// Replaces every match of `regex` in `text` with the result of `transform`,
/// mirroring JavaScript's `text.replace(regex, fn)`. `transform` receives the
/// full match plus each positional capture group (`nil` when the group did not
/// participate), and returns the replacement string.
func regexReplace(_ text: String,
                  regex: NSRegularExpression,
                  transform: (_ full: String, _ groups: [String?]) -> String) -> String {
    let ns = text as NSString
    let matches = regex.matches(in: text, range: NSRange(location: 0, length: ns.length))
    var result = ""
    var lastEnd = 0
    for m in matches {
        result += ns.substring(with: NSRange(location: lastEnd, length: m.range.location - lastEnd))
        let groups = (1...m.numberOfRanges).map { m.group($0, in: text) }
        result += transform(ns.substring(with: m.range), groups)
        lastEnd = m.range.location + m.range.length
    }
    result += ns.substring(from: lastEnd)
    return result
}

/// Splits `text` on every match of `regex`, mirroring JavaScript's
/// `text.split(regex)` (no capture groups): the pieces between matches are
/// kept, including empty strings at the boundaries.
func regexSplit(_ text: String, regex: NSRegularExpression) -> [String] {
    let ns = text as NSString
    let matches = regex.matches(in: text, range: NSRange(location: 0, length: ns.length))
    var parts: [String] = []
    var lastEnd = 0
    for m in matches {
        parts.append(ns.substring(with: NSRange(location: lastEnd, length: m.range.location - lastEnd)))
        lastEnd = m.range.location + m.range.length
    }
    parts.append(ns.substring(from: lastEnd))
    return parts
}
