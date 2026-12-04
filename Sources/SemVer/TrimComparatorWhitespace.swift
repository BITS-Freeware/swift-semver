import Foundation

// Ported from node-semver's `internal/trim-comparator-whitespace.js`.
//
// Reproduce the `safeRe[COMPARATORTRIM]` replacement boundaries, not version
// validation. The original is a hand-written scanner that removes the single
// whitespace character between a comparison operator and its version (so
// `> 1.2.3` becomes `>1.2.3`), while leaving everything else untouched.

private let maxLength = 256
private let maxSafeBuildLength = 250

private let whitespaceCharacters: Set<Character> = [
    "\t", "\n", "\u{0B}", "\u{0C}", "\r", " ",
    "\u{A0}", "\u{1680}",
    "\u{2000}", "\u{2001}", "\u{2002}", "\u{2003}", "\u{2004}", "\u{2005}",
    "\u{2006}", "\u{2007}", "\u{2008}", "\u{2009}", "\u{200A}",
    "\u{2028}", "\u{2029}", "\u{202F}", "\u{205F}", "\u{3000}", "\u{FEFF}",
]

private func isWhitespace(_ c: Character?) -> Bool {
    guard let c else { return false }
    return whitespaceCharacters.contains(c)
}

private func isVersionPrefix(_ c: Character?) -> Bool {
    guard let c else { return false }
    return c == "v" || c == "=" || isWhitespace(c)
}

private func isDigit(_ c: Character?) -> Bool {
    guard let c else { return false }
    return c >= "0" && c <= "9"
}

/// Reads a character, or `nil` past the end. JavaScript's `range[i]` is
/// `undefined` out of bounds, so every `is*` check below returns `false`
/// there; the Swift port must reproduce that instead of trapping.
private func charAt(_ range: [Character], _ i: Int) -> Character? {
    i >= 0 && i < range.count ? range[i] : nil
}

private func isLetter(_ c: Character?) -> Bool {
    guard let c else { return false }
    return (c >= "a" && c <= "z") || (c >= "A" && c <= "Z")
}

private func isIdentifierCharacter(_ c: Character?) -> Bool {
    guard let c else { return false }
    return isDigit(c) || isLetter(c) || c == "-"
}

private func isVersionStart(_ c: Character?) -> Bool {
    guard let c else { return false }
    return isDigit(c) || c == "x" || c == "X" || c == "*"
}

/// Remembers the last two rows of digits so their characters need not be reread.
private struct DigitRunCache {
    var start = -1
    var end = -1
    var previousStart = -1
    var previousEnd = -1
}

private func findDigitsEndIndex(_ range: [Character], _ start: Int, _ limit: Int,
                                _ digitRuns: inout DigitRunCache) -> Int {
    if !isDigit(charAt(range, start)) { return start }
    if start >= digitRuns.start && start < digitRuns.end {
        return min(start + limit, digitRuns.end)
    }
    if start >= digitRuns.previousStart && start < digitRuns.previousEnd {
        return min(start + limit, digitRuns.previousEnd)
    }
    var end = start + 1
    while end < range.count && isDigit(range[end]) { end += 1 }
    digitRuns.previousStart = digitRuns.start
    digitRuns.previousEnd = digitRuns.end
    digitRuns.start = start
    digitRuns.end = end
    return min(start + limit, end)
}

private func findVersionNumberEndIndex(_ range: [Character], _ start: Int, _ loose: Bool,
                                       _ digitRuns: inout DigitRunCache) -> Int {
    if !loose && charAt(range, start) == "0" { return start + 1 }
    return findDigitsEndIndex(range, start, loose ? maxLength : maxLength + 1, &digitRuns)
}

private func findPrereleaseIdentifierEndIndex(_ range: [Character], _ start: Int, _ loose: Bool,
                                              _ digitRuns: inout DigitRunCache) -> Int {
    let digitsEnd = findDigitsEndIndex(range, start, maxLength, &digitRuns)
    if digitsEnd < range.count && (isLetter(range[digitsEnd]) || range[digitsEnd] == "-") {
        var end = digitsEnd + 1
        let limit = end + maxSafeBuildLength
        while end < limit && end < range.count && isIdentifierCharacter(range[end]) { end += 1 }
        return end
    }
    return findVersionNumberEndIndex(range, start, loose, &digitRuns)
}

private func findPrereleaseEndIndex(_ range: [Character], _ start: Int, _ loose: Bool,
                                    _ digitRuns: inout DigitRunCache) -> Int {
    let hyphen = start < range.count && range[start] == "-"
    if !loose && !hyphen { return start }
    let identifierStart = start + (hyphen ? 1 : 0)
    var end = findPrereleaseIdentifierEndIndex(range, identifierStart, loose, &digitRuns)
    if end == identifierStart {
        if !loose || !hyphen { return start }
        end = findPrereleaseIdentifierEndIndex(range, start, loose, &digitRuns)
    }
    while end < range.count && range[end] == "." {
        let next = findPrereleaseIdentifierEndIndex(range, end + 1, loose, &digitRuns)
        if next == end + 1 { break }
        end = next
    }
    return end
}

private func findBuildIdentifierEndIndex(_ range: [Character], _ start: Int) -> Int {
    var end = start
    while end - start < maxSafeBuildLength && end < range.count
        && isIdentifierCharacter(range[end]) {
        end += 1
    }
    return end
}

private func findBuildEndIndex(_ range: [Character], _ start: Int) -> Int {
    if start >= range.count || range[start] != "+" { return start }
    var end = findBuildIdentifierEndIndex(range, start + 1)
    if end == start + 1 { return start }
    while end < range.count && range[end] == "." {
        let next = findBuildIdentifierEndIndex(range, end + 1)
        if next == end + 1 { break }
        end = next
    }
    return end
}

private func findLooseFullVersionEndIndex(_ range: [Character], _ start: Int,
                                          _ digitRuns: inout DigitRunCache) -> Int {
    var end = start
    for component in 0..<3 {
        let next = findVersionNumberEndIndex(range, end, true, &digitRuns)
        if next == end { return start }
        end = next
        if component < 2 {
            if end >= range.count || range[end] != "." { return start }
            end += 1
        }
    }
    let prereleaseEnd = findPrereleaseEndIndex(range, end, true, &digitRuns)
    return findBuildEndIndex(range, prereleaseEnd)
}

private func findPartialVersionComponentEndIndex(_ range: [Character], _ start: Int,
                                                 _ digitRuns: inout DigitRunCache) -> Int {
    if isDigit(charAt(range, start)) {
        return findVersionNumberEndIndex(range, start, false, &digitRuns)
    }
    return isVersionStart(charAt(range, start)) ? start + 1 : start
}

private func findPartialVersionEndIndex(_ range: [Character], _ start: Int,
                                        _ digitRuns: inout DigitRunCache) -> Int {
    var end = findPartialVersionComponentEndIndex(range, start, &digitRuns)
    for _ in 0..<2 {
        if end >= range.count || range[end] != "." { return end }
        let next = findPartialVersionComponentEndIndex(range, end + 1, &digitRuns)
        if next == end + 1 { return end }
        end = next
    }
    let prereleaseEnd = findPrereleaseEndIndex(range, end, false, &digitRuns)
    return findBuildEndIndex(range, prereleaseEnd)
}

private func findVersionEndIndex(_ range: [Character], _ start: Int,
                                 _ digitRuns: inout DigitRunCache) -> Int {
    let fullVersionEnd = findLooseFullVersionEndIndex(range, start, &digitRuns)
    return fullVersionEnd != start
        ? fullVersionEnd
        : findPartialVersionEndIndex(range, start, &digitRuns)
}

private func findRemovableWhitespaceIndex(_ range: [Character], _ matchStart: Int) -> Int {
    var position = matchStart
    if position < range.count && isWhitespace(range[position]) { position += 1 }
    if position < range.count && (range[position] == "<" || range[position] == ">") { position += 1 }
    if position < range.count && range[position] == "=" { position += 1 }
    return position < range.count && isWhitespace(range[position]) ? position : -1
}

/// Joins an operator to its version, turning `> 1.2.3` into `>1.2.3`.
func trimComparatorWhitespace(_ range: String) -> String {
    let chars = Array(range)
    var result = ""
    var copyFrom = 0
    var cursor = 0
    var digitRuns = DigitRunCache()

    while cursor < chars.count {
        let matchStart = cursor
        if chars[cursor] == "<" || chars[cursor] == ">" {
            cursor += 1
        } else if !isVersionPrefix(chars[cursor]) && !isVersionStart(chars[cursor]) {
            cursor += 1
            continue
        }

        while cursor < chars.count && isVersionPrefix(chars[cursor]) { cursor += 1 }
        if cursor >= chars.count || !isVersionStart(chars[cursor]) { continue }

        let whitespacePosition = findRemovableWhitespaceIndex(chars, matchStart)
        if whitespacePosition != -1 {
            result += String(chars[copyFrom..<whitespacePosition])
            copyFrom = whitespacePosition + 1
        }

        cursor = findVersionEndIndex(chars, cursor, &digitRuns)
    }

    return result + String(chars[copyFrom...])
}
