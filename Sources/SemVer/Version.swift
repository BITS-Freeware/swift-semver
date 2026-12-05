import Foundation

/// Options controlling how a version string is parsed.
public struct ParseOptions: Sendable, Hashable {
    /// When `true`, a leading `v` or `=` and surrounding whitespace are allowed.
    /// Strict parsing (the default) rejects them.
    public var loose: Bool
    /// The maximum number of characters a version string may have.
    /// `nil` means no limit.
    public var maxLength: Int?
    /// When `true`, ranges include prerelease versions when testing.
    public var includePrerelease: Bool

    public init(loose: Bool = false, maxLength: Int? = 256, includePrerelease: Bool = false) {
        self.loose = loose
        self.maxLength = maxLength
        self.includePrerelease = includePrerelease
    }

    public static let strict = ParseOptions()
    public static let loose = ParseOptions(loose: true)
}

/// A Semantic Versioning 2.0.0 version.
///
/// Numeric parts are arbitrary length, so a part above `UInt64.max` still
/// parses and compares correctly.
public struct Version: Sendable {
    public let major: BigInt
    public let minor: BigInt
    public let patch: BigInt
    /// Prerelease identifiers, in order. Empty for a release version.
    public let prerelease: [String]
    /// Build metadata identifiers, in order. Empty when none is present.
    public let build: [String]

    public init(major: BigInt, minor: BigInt, patch: BigInt,
                prerelease: [String] = [], build: [String] = []) {
        self.major = major
        self.minor = minor
        self.patch = patch
        self.prerelease = prerelease
        self.build = build
    }

    public init(major: UInt64, minor: UInt64, patch: UInt64,
                prerelease: [String] = [], build: [String] = []) {
        self.init(major: BigInt(major), minor: BigInt(minor), patch: BigInt(patch),
                  prerelease: prerelease, build: build)
    }

    /// Parses a version string.
    ///
    /// - Parameters:
    ///   - text: The version text.
    ///   - options: Parsing options. Defaults to strict.
    /// - Returns: The parsed version, or `nil` if the text is not a valid version.
    public static func parse(_ text: String, options: ParseOptions = .strict) -> Version? {
        var s = Substring(text)
        if let limit = options.maxLength, text.count > limit { return nil }

        if options.loose {
            // Loose: optional leading v, =, and surrounding whitespace.
            s = s.trimming(whitespace: true)
            while let ch = s.first, ch == "v" || ch == "=" || ch.isWhitespace {
                s = s.dropFirst()
            }
            s = s.trimming(whitespace: true)
        } else {
            // Strict: an optional single leading 'v' (but not '=' or whitespace).
            if s.hasPrefix("v") { s = s.dropFirst() }
        }

        guard let major = parseNumeric(&s, loose: options.loose) else { return nil }
        guard s.hasPrefix(".") else { return nil }
        s = s.dropFirst()
        guard let minor = parseNumeric(&s, loose: options.loose) else { return nil }
        guard s.hasPrefix(".") else { return nil }
        s = s.dropFirst()
        guard let patch = parseNumeric(&s, loose: options.loose) else { return nil }

        var prerelease: [String] = []
        var build: [String] = []

        // Prerelease: strict requires a leading `-`; loose allows the hyphen to
        // be omitted (node-semver's PRERELEASELOOSE uses `-?`), so `1.2.3tag`
        // parses as `1.2.3-tag` in loose mode.
        if s.hasPrefix("-") {
            let saved = s
            s = s.dropFirst()
            if let pre = parseDotIdentifiers(&s, stopAt: "+", loose: options.loose) {
                prerelease = pre
            } else if options.loose {
                // node-semver's PRERELEASELOOSE is `-?(...)`: the hyphen is
                // optional, so a bare `-` falls back to a single `-`
                // identifier (e.g. "1.2.3-" → ["-"]).
                s = saved
                s = s.dropFirst()
                if s.isEmpty {
                    prerelease = ["-"]
                    s = Substring()
                } else {
                    return nil
                }
            } else {
                return nil
            }
        } else if options.loose,
                  let ch = s.first,
                  ch.isLetter || ch.isNumber,
                  ch.isASCII {
            guard let pre = parseDotIdentifiers(&s, stopAt: "+", loose: true) else { return nil }
            prerelease = pre
        }
        if s.hasPrefix("+") {
            s = s.dropFirst()
            guard let b = parseDotIdentifiers(&s, stopAt: nil, loose: options.loose) else { return nil }
            build = b
        }
        if !s.isEmpty { return nil }

        // node-semver rejects any numeric part above Number.MAX_SAFE_INTEGER.
        if major > Version.maxSafeInteger
            || minor > Version.maxSafeInteger
            || patch > Version.maxSafeInteger {
            return nil
        }

        let pre = numberifyPrerelease(prerelease)
        return Version(major: major, minor: minor, patch: patch,
                       prerelease: pre, build: build)
    }

    /// `Number.MAX_SAFE_INTEGER` (2^53 - 1): the largest numeric part node-semver
    /// accepts for major, minor and patch.
    static let maxSafeInteger = BigInt(decimalString: "9007199254740991")!

    /// Parses a version string, throwing if it is invalid.
    public static func parseThrowing(_ text: String,
                                     options: ParseOptions = .strict) throws -> Version {
        guard let v = parse(text, options: options) else {
            throw SemVerError.invalidVersion(text)
        }
        return v
    }

    /// The canonical string form: `MAJOR.MINOR.PATCH[-PRERELEASE][+BUILD]`.
    public var description: String {
        var out = "\(major).\(minor).\(patch)"
        if !prerelease.isEmpty { out += "-" + prerelease.joined(separator: ".") }
        if !build.isEmpty { out += "+" + build.joined(separator: ".") }
        return out
    }

    /// Compares precedence exactly as SemVer 2.0.0 section 11 defines it.
    /// Build metadata is ignored.
    public func comparePrecedence(_ other: Version) -> Int {
        if major != other.major { return major < other.major ? -1 : 1 }
        if minor != other.minor { return minor < other.minor ? -1 : 1 }
        if patch != other.patch { return patch < other.patch ? -1 : 1 }
        // A version with a prerelease has lower precedence than one without.
        if prerelease.isEmpty && !other.prerelease.isEmpty { return 1 }
        if !prerelease.isEmpty && other.prerelease.isEmpty { return -1 }
        if prerelease.isEmpty && other.prerelease.isEmpty { return 0 }
        return comparePrereleaseIdentifiers(prerelease, other.prerelease)
    }

    /// True if this version has a prerelease component.
    public var isPrerelease: Bool { !prerelease.isEmpty }
}

extension Version: Comparable {
    public static func < (lhs: Version, rhs: Version) -> Bool {
        lhs.comparePrecedence(rhs) < 0
    }
    public static func > (lhs: Version, rhs: Version) -> Bool {
        lhs.comparePrecedence(rhs) > 0
    }
    public static func <= (lhs: Version, rhs: Version) -> Bool {
        lhs.comparePrecedence(rhs) <= 0
    }
    public static func >= (lhs: Version, rhs: Version) -> Bool {
        lhs.comparePrecedence(rhs) >= 0
    }
}

extension Version: Hashable {
    public func hash(into hasher: inout Hasher) {
        hasher.combine(major)
        hasher.combine(minor)
        hasher.combine(patch)
        hasher.combine(prerelease)
    }
    public static func == (lhs: Version, rhs: Version) -> Bool {
        lhs.major == rhs.major && lhs.minor == rhs.minor &&
        lhs.patch == rhs.patch && lhs.prerelease == rhs.prerelease
    }
}

extension Version: Codable {
    public init(from decoder: Decoder) throws {
        let c = try decoder.singleValueContainer()
        let text = try c.decode(String.self)
        guard let v = Version.parse(text) else {
            throw DecodingError.dataCorruptedError(
                in: c, debugDescription: "invalid version: \(text)")
        }
        self = v
    }
    public func encode(to encoder: Encoder) throws {
        var c = encoder.singleValueContainer()
        try c.encode(description)
    }
}

// MARK: - Prerelease precedence (SemVer 2.0.0 section 11.4)

/// Compares two prerelease identifier lists per SemVer 2.0.0 section 11.4.
///
/// - Identifiers consisting of only digits are compared numerically.
/// - Identifiers with letters or hyphens are compared lexically in ASCII sort
///   order.
/// - Numeric identifiers always have lower precedence than non-numeric
///   identifiers.
/// - A larger set of prerelease identifiers has higher precedence than a
///   smaller set, if all of the preceding identifiers are equal.
private func comparePrereleaseIdentifiers(_ a: [String], _ b: [String]) -> Int {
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

func isNumericIdentifier(_ s: String) -> Bool {
    !s.isEmpty && s.allSatisfy { $0.isNumber && $0.isASCII }
}

// MARK: - Errors

/// Errors thrown by the throwing APIs.
public enum SemVerError: Error, Sendable, CustomStringConvertible {
    case invalidVersion(String)
    case invalidRange(String)
    case invalidComparator(String)

    public var description: String {
        switch self {
        case .invalidVersion(let s): return "invalid version: \(s)"
        case .invalidRange(let s): return "invalid range: \(s)"
        case .invalidComparator(let s): return "invalid comparator: \(s)"
        }
    }
}

// MARK: - Parsing helpers

private func numberifyPrerelease(_ ids: [String]) -> [String] {
    ids.map { id in
        guard !id.isEmpty, id.allSatisfy({ $0 >= "0" && $0 <= "9" }) else { return id }
        guard let n = BigInt(decimalString: id) else { return id }
        if n < Version.maxSafeInteger {
            return n.description
        }
        return id
    }
}

private func parseNumeric(_ s: inout Substring, loose: Bool) -> BigInt? {
    var digits = Substring()
    while let ch = s.first, ch.isNumber, ch.isASCII {
        digits.append(ch)
        s = s.dropFirst()
    }
    guard !digits.isEmpty else { return nil }
    // Strict rejects leading zeros (e.g. "01"); loose allows them.
    if !loose && digits.count > 1 && digits.first == "0" { return nil }
    return BigInt(decimalString: String(digits))
}

private func parseDotIdentifiers(_ s: inout Substring, stopAt: Character?, loose: Bool) -> [String]? {
    var ids: [String] = []
    var current = Substring()
    while true {
        guard let ch = s.first else { break }
        if let stop = stopAt, ch == stop { break }
        if ch == "." {
            guard !current.isEmpty else { return nil }
            ids.append(String(current))
            current = Substring()
            s = s.dropFirst()
            continue
        }
        if ch.isLetter || ch.isNumber || ch == "-" {
            current.append(ch)
            s = s.dropFirst()
        } else {
            return nil
        }
    }
    guard !current.isEmpty else { return nil }
    ids.append(String(current))
    // A numeric identifier must not have a leading zero in strict mode
    // (node-semver's NUMERICIDENTIFIER is `0|[1-9]\d*`). Loose mode uses
    // NUMERICIDENTIFIERLOOSE (`\d+`), which allows leading zeros.
    if !loose {
        for id in ids {
            if let n = BigInt(decimalString: id), n.isZero == false,
               id.count > 1, id.first == "0" {
                return nil
            }
        }
    }
    return ids
}

extension BigInt {
    /// Returns `self + one`.
    func adding(_ one: Int) -> BigInt {
        var limbs = self.limbs
        if limbs.isEmpty { return BigInt(UInt64(one)) }
        var carry = UInt32(one)
        var i = limbs.count - 1
        while i >= 0 {
            let sum = UInt64(limbs[i]) + UInt64(carry)
            limbs[i] = UInt32(sum & 0xFFFFFFFF)
            carry = UInt32(sum >> 32)
            i -= 1
        }
        if carry > 0 { limbs.insert(carry, at: 0) }
        return BigInt(limbs: limbs)
    }
}

extension Substring {
    func trimming(whitespace: Bool) -> Substring {
        var s = self
        while let ch = s.first, ch.isWhitespace { s = s.dropFirst() }
        while let ch = s.last, ch.isWhitespace { s = s.dropLast() }
        return s
    }
}
