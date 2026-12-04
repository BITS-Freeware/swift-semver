import Foundation

/// The regular expressions node-semver uses to tokenize, validate and parse
/// version and range strings, ported from `internal/re.js`.
///
/// node-semver parses with the *safe* regexes (the DoS-hardened variants), so
/// that is what this table compiles. Capture groups are positional, exactly as
/// in the JavaScript source, so callers read them by index.
enum RangeRe {
    /// The raw pattern sources, in the same order node-semver assigns them.
    static let src: [String] = [
        // NUMERICIDENTIFIER
        "0|[1-9]\\d*",
        // NUMERICIDENTIFIERLOOSE
        "\\d+",
        // NONNUMERICIDENTIFIER
        "\\d*[a-zA-Z-][a-zA-Z0-9-]*",
        // MAINVERSION
        "(0|[1-9]\\d*)\\.(0|[1-9]\\d*)\\.(0|[1-9]\\d*)",
        // MAINVERSIONLOOSE
        "(\\d+)\\.(\\d+)\\.(\\d+)",
        // PRERELEASEIDENTIFIER
        "(?:(\\d*[a-zA-Z-][a-zA-Z0-9-]*)|(0|[1-9]\\d*))",
        // PRERELEASEIDENTIFIERLOOSE
        "(?:(\\d*[a-zA-Z-][a-zA-Z0-9-]*)|(\\d+))",
        // PRERELEASE
        "(?:-((?:(\\d*[a-zA-Z-][a-zA-Z0-9-]*)|(0|[1-9]\\d*))(?:\\.((?:(\\d*[a-zA-Z-][a-zA-Z0-9-]*)|(0|[1-9]\\d*))))*))",
        // PRERELEASELOOSE
        "(?:-?((?:(\\d*[a-zA-Z-][a-zA-Z0-9-]*)|(\\d+))(?:\\.((?:(\\d*[a-zA-Z-][a-zA-Z0-9-]*)|(\\d+))))*))",
        // BUILDIDENTIFIER
        "[a-zA-Z0-9-]+",
        // BUILD
        "(?:\\+([a-zA-Z0-9-]+(?:\\.[a-zA-Z0-9-]+)*))",
        // FULLPLAIN
        "v?(0|[1-9]\\d*)\\.(0|[1-9]\\d*)\\.(0|[1-9]\\d*)(?:-((?:(\\d*[a-zA-Z-][a-zA-Z0-9-]*)|(0|[1-9]\\d*))(?:\\.((?:(\\d*[a-zA-Z-][a-zA-Z0-9-]*)|(0|[1-9]\\d*))))*))?(?:\\+([a-zA-Z0-9-]+(?:\\.[a-zA-Z0-9-]+)*))?",
        // FULL
        "^v?(0|[1-9]\\d*)\\.(0|[1-9]\\d*)\\.(0|[1-9]\\d*)(?:-((?:(\\d*[a-zA-Z-][a-zA-Z0-9-]*)|(0|[1-9]\\d*))(?:\\.((?:(\\d*[a-zA-Z-][a-zA-Z0-9-]*)|(0|[1-9]\\d*))))*))?(?:\\+([a-zA-Z0-9-]+(?:\\.[a-zA-Z0-9-]+)*))?$",
        // LOOSEPLAIN
        "[v=\\s]*(\\d+)\\.(\\d+)\\.(\\d+)(?:-?((?:(\\d*[a-zA-Z-][a-zA-Z0-9-]*)|(\\d+))(?:\\.((?:(\\d*[a-zA-Z-][a-zA-Z0-9-]*)|(\\d+))))*))?(?:\\+([a-zA-Z0-9-]+(?:\\.[a-zA-Z0-9-]+)*))?",
        // LOOSE
        "^[v=\\s]*(\\d+)\\.(\\d+)\\.(\\d+)(?:-?((?:(\\d*[a-zA-Z-][a-zA-Z0-9-]*)|(\\d+))(?:\\.((?:(\\d*[a-zA-Z-][a-zA-Z0-9-]*)|(\\d+))))*))?(?:\\+([a-zA-Z0-9-]+(?:\\.[a-zA-Z0-9-]+)*))?$",
        // GTLT
        "((?:<|>)?=?)",
        // XRANGEIDENTIFIERLOOSE
        "(\\d+|x|X|\\*)",
        // XRANGEIDENTIFIER
        "(0|[1-9]\\d*|x|X|\\*)",
        // XRANGEPLAIN
        "[v=\\s]*(0|[1-9]\\d*|x|X|\\*)(?:\\.(0|[1-9]\\d*|x|X|\\*)(?:\\.(0|[1-9]\\d*|x|X|\\*)(?:-((?:(\\d*[a-zA-Z-][a-zA-Z0-9-]*)|(0|[1-9]\\d*))(?:\\.((?:(\\d*[a-zA-Z-][a-zA-Z0-9-]*)|(0|[1-9]\\d*))))*))?(?:\\+([a-zA-Z0-9-]+(?:\\.[a-zA-Z0-9-]+)*))?)?)?",
        // XRANGEPLAINLOOSE
        "[v=\\s]*(\\d+|x|X|\\*)(?:\\.(\\d+|x|X|\\*)(?:\\.(\\d+|x|X|\\*)(?:-?((?:(\\d*[a-zA-Z-][a-zA-Z0-9-]*)|(\\d+))(?:\\.((?:(\\d*[a-zA-Z-][a-zA-Z0-9-]*)|(\\d+))))*))?(?:\\+([a-zA-Z0-9-]+(?:\\.[a-zA-Z0-9-]+)*))?)?)?",
        // XRANGE
        "^(?:(?:<|>)?=?)\\s*[v=\\s]*(0|[1-9]\\d*|x|X|\\*)(?:\\.(0|[1-9]\\d*|x|X|\\*)(?:\\.(0|[1-9]\\d*|x|X|\\*)(?:-((?:(\\d*[a-zA-Z-][a-zA-Z0-9-]*)|(0|[1-9]\\d*))(?:\\.((?:(\\d*[a-zA-Z-][a-zA-Z0-9-]*)|(0|[1-9]\\d*))))*))?(?:\\+([a-zA-Z0-9-]+(?:\\.[a-zA-Z0-9-]+)*))?)?)?$",
        // XRANGELOOSE
        "^(?:(?:<|>)?=?)\\s*[v=\\s]*(\\d+|x|X|\\*)(?:\\.(\\d+|x|X|\\*)(?:\\.(\\d+|x|X|\\*)(?:-?((?:(\\d*[a-zA-Z-][a-zA-Z0-9-]*)|(\\d+))(?:\\.((?:(\\d*[a-zA-Z-][a-zA-Z0-9-]*)|(\\d+))))*))?(?:\\+([a-zA-Z0-9-]+(?:\\.[a-zA-Z0-9-]+)*))?)?)?$",
        // COERCEPLAIN
        "(^|[^\\d])(\\d{1,16})(?:\\.(\\d{1,16}))?(?:\\.(\\d{1,16}))?",
        // COERCE
        "(^|[^\\d])(\\d{1,16})(?:\\.(\\d{1,16}))?(?:\\.(\\d{1,16}))?(?:$|[^\\d])",
        // COERCEFULL
        "(^|[^\\d])(\\d{1,16})(?:\\.(\\d{1,16}))?(?:\\.(\\d{1,16}))?(?:-((?:(\\d*[a-zA-Z-][a-zA-Z0-9-]*)|(0|[1-9]\\d*))(?:\\.((?:(\\d*[a-zA-Z-][a-zA-Z0-9-]*)|(0|[1-9]\\d*))))*))?(?:\\+([a-zA-Z0-9-]+(?:\\.[a-zA-Z0-9-]+)*))?(?:$|[^\\d])",
        // COERCERTL
        "(^|[^\\d])(\\d{1,16})(?:\\.(\\d{1,16}))?(?:\\.(\\d{1,16}))?(?:$|[^\\d])",
        // COERCERTLFULL
        "(^|[^\\d])(\\d{1,16})(?:\\.(\\d{1,16}))?(?:\\.(\\d{1,16}))?(?:-((?:(\\d*[a-zA-Z-][a-zA-Z0-9-]*)|(0|[1-9]\\d*))(?:\\.((?:(\\d*[a-zA-Z-][a-zA-Z0-9-]*)|(0|[1-9]\\d*))))*))?(?:\\+([a-zA-Z0-9-]+(?:\\.[a-zA-Z0-9-]+)*))?(?:$|[^\\d])",
        // LONETILDE
        "(?:~>?)",
        // TILDETRIM
        "(\\s*)(?:~>?)\\s+",
        // TILDE
        "^(?:(?:~>?))[v=\\s]*(0|[1-9]\\d*|x|X|\\*)(?:\\.(0|[1-9]\\d*|x|X|\\*)(?:\\.(0|[1-9]\\d*|x|X|\\*)(?:-((?:(\\d*[a-zA-Z-][a-zA-Z0-9-]*)|(0|[1-9]\\d*))(?:\\.((?:(\\d*[a-zA-Z-][a-zA-Z0-9-]*)|(0|[1-9]\\d*))))*))?(?:\\+([a-zA-Z0-9-]+(?:\\.[a-zA-Z0-9-]+)*))?)?)?$",
        // TILDELOOSE
        "^(?:(?:~>?))[v=\\s]*(\\d+|x|X|\\*)(?:\\.(\\d+|x|X|\\*)(?:\\.(\\d+|x|X|\\*)(?:-?((?:(\\d*[a-zA-Z-][a-zA-Z0-9-]*)|(\\d+))(?:\\.((?:(\\d*[a-zA-Z-][a-zA-Z0-9-]*)|(\\d+))))*))?(?:\\+([a-zA-Z0-9-]+(?:\\.[a-zA-Z0-9-]+)*))?)?)?$",
        // LONECARET
        "(?:\\^)",
        // CARETTRIM
        "(\\s*)(?:\\^)\\s+",
        // CARET
        "^(?:(?:\\^))[v=\\s]*(0|[1-9]\\d*|x|X|\\*)(?:\\.(0|[1-9]\\d*|x|X|\\*)(?:\\.(0|[1-9]\\d*|x|X|\\*)(?:-((?:(\\d*[a-zA-Z-][a-zA-Z0-9-]*)|(0|[1-9]\\d*))(?:\\.((?:(\\d*[a-zA-Z-][a-zA-Z0-9-]*)|(0|[1-9]\\d*))))*))?(?:\\+([a-zA-Z0-9-]+(?:\\.[a-zA-Z0-9-]+)*))?)?)?$",
        // CARETLOOSE
        "^(?:(?:\\^))[v=\\s]*(\\d+|x|X|\\*)(?:\\.(\\d+|x|X|\\*)(?:\\.(\\d+|x|X|\\*)(?:-?((?:(\\d*[a-zA-Z-][a-zA-Z0-9-]*)|(\\d+))(?:\\.((?:(\\d*[a-zA-Z-][a-zA-Z0-9-]*)|(\\d+))))*))?(?:\\+([a-zA-Z0-9-]+(?:\\.[a-zA-Z0-9-]+)*))?)?)?$",
        // COMPARATORLOOSE
        "^((?:<|>)?=?)\\s*([v=\\s]*(\\d+)\\.(\\d+)\\.(\\d+)(?:-?((?:(\\d*[a-zA-Z-][a-zA-Z0-9-]*)|(\\d+))(?:\\.((?:(\\d*[a-zA-Z-][a-zA-Z0-9-]*)|(\\d+))))*))?(?:\\+([a-zA-Z0-9-]+(?:\\.[a-zA-Z0-9-]+)*))?)?$|^$",
        // COMPARATOR
        "^((?:<|>)?=?)\\s*(v?(0|[1-9]\\d*)\\.(0|[1-9]\\d*)\\.(0|[1-9]\\d*)(?:-((?:(\\d*[a-zA-Z-][a-zA-Z0-9-]*)|(0|[1-9]\\d*))(?:\\.((?:(\\d*[a-zA-Z-][a-zA-Z0-9-]*)|(0|[1-9]\\d*))))*))?(?:\\+([a-zA-Z0-9-]+(?:\\.[a-zA-Z0-9-]+)*))?)?$|^$",
        // COMPARATORTRIM
        "(\\s*)((?:<|>)?=?)\\s*([v=\\s]*(\\d+)\\.(\\d+)\\.(\\d+)(?:-?((?:(\\d*[a-zA-Z-][a-zA-Z0-9-]*)|(\\d+))(?:\\.((?:(\\d*[a-zA-Z-][a-zA-Z0-9-]*)|(\\d+))))*))?(?:\\+([a-zA-Z0-9-]+(?:\\.[a-zA-Z0-9-]+)*))?)|[v=\\s]*(0|[1-9]\\d*|x|X|\\*)(?:\\.(0|[1-9]\\d*|x|X|\\*)(?:\\.(0|[1-9]\\d*|x|X|\\*)(?:-((?:(\\d*[a-zA-Z-][a-zA-Z0-9-]*)|(0|[1-9]\\d*))(?:\\.((?:(\\d*[a-zA-Z-][a-zA-Z0-9-]*)|(0|[1-9]\\d*))))*))?(?:\\+([a-zA-Z0-9-]+(?:\\.[a-zA-Z0-9-]+)*))?)?)?",
        // HYPHENRANGE
        "^\\s*[v=\\s]*(0|[1-9]\\d*|x|X|\\*)(?:\\.(0|[1-9]\\d*|x|X|\\*)(?:\\.(0|[1-9]\\d*|x|X|\\*)(?:-((?:(\\d*[a-zA-Z-][a-zA-Z0-9-]*)|(0|[1-9]\\d*))(?:\\.((?:(\\d*[a-zA-Z-][a-zA-Z0-9-]*)|(0|[1-9]\\d*))))*))?(?:\\+([a-zA-Z0-9-]+(?:\\.[a-zA-Z0-9-]+)*))?)?)?\\s+-\\s+[v=\\s]*(0|[1-9]\\d*|x|X|\\*)(?:\\.(0|[1-9]\\d*|x|X|\\*)(?:\\.(0|[1-9]\\d*|x|X|\\*)(?:-((?:(\\d*[a-zA-Z-][a-zA-Z0-9-]*)|(0|[1-9]\\d*))(?:\\.((?:(\\d*[a-zA-Z-][a-zA-Z0-9-]*)|(0|[1-9]\\d*))))*))?(?:\\+([a-zA-Z0-9-]+(?:\\.[a-zA-Z0-9-]+)*))?)?)?\\s*$",
        // HYPHENRANGELOOSE
        "^\\s*[v=\\s]*(\\d+|x|X|\\*)(?:\\.(\\d+|x|X|\\*)(?:\\.(\\d+|x|X|\\*)(?:-?((?:(\\d*[a-zA-Z-][a-zA-Z0-9-]*)|(\\d+))(?:\\.((?:(\\d*[a-zA-Z-][a-zA-Z0-9-]*)|(\\d+))))*))?(?:\\+([a-zA-Z0-9-]+(?:\\.[a-zA-Z0-9-]+)*))?)?)?\\s+-\\s+[v=\\s]*(\\d+|x|X|\\*)(?:\\.(\\d+|x|X|\\*)(?:\\.(\\d+|x|X|\\*)(?:-?((?:(\\d*[a-zA-Z-][a-zA-Z0-9-]*)|(\\d+))(?:\\.((?:(\\d*[a-zA-Z-][a-zA-Z0-9-]*)|(\\d+))))*))?(?:\\+([a-zA-Z0-9-]+(?:\\.[a-zA-Z0-9-]+)*))?)?)?\\s*$",
        // STAR
        "(<|>)?=?\\s*\\*",
        // GTE0
        "^\\s*>=\\s*0\\.0\\.0\\s*$",
        // GTE0PRE
        "^\\s*>=\\s*0\\.0\\.0-0\\s*$",
    ]

    /// The DoS-hardened pattern sources, as node-semver's `makeSafeRegex`
    /// produces them.
    static let safeSrc: [String] = src.map(makeSafeRegex)

    /// Token names, in the same order as `src`.
    static let names: [String] = [
        "NUMERICIDENTIFIER", "NUMERICIDENTIFIERLOOSE", "NONNUMERICIDENTIFIER",
        "MAINVERSION", "MAINVERSIONLOOSE", "PRERELEASEIDENTIFIER",
        "PRERELEASEIDENTIFIERLOOSE", "PRERELEASE", "PRERELEASELOOSE",
        "BUILDIDENTIFIER", "BUILD", "FULLPLAIN", "FULL", "LOOSEPLAIN", "LOOSE",
        "GTLT", "XRANGEIDENTIFIERLOOSE", "XRANGEIDENTIFIER", "XRANGEPLAIN",
        "XRANGEPLAINLOOSE", "XRANGE", "XRANGELOOSE", "COERCEPLAIN", "COERCE",
        "COERCEFULL", "COERCERTL", "COERCERTLFULL", "LONETILDE", "TILDETRIM",
        "TILDE", "TILDELOOSE", "LONECARET", "CARETTRIM", "CARET", "CARETLOOSE",
        "COMPARATORLOOSE", "COMPARATOR", "COMPARATORTRIM", "HYPHENRANGE",
        "HYPHENRANGELOOSE", "STAR", "GTE0", "GTE0PRE",
    ]

    /// The index of each token name, as node-semver's `t` table.
    static let t: [String: Int] = {
        var map: [String: Int] = [:]
        for (i, name) in names.enumerated() { map[name] = i }
        return map
    }()

    /// The replacement strings node-semver exports for the trim regexes.
    static let tildeTrimReplace = "$1~"
    static let caretTrimReplace = "$1^"
    static let comparatorTrimReplace = "$1$2$3"

    /// The unbounded build-metadata stripper used by `parseRange`.
    static let buildStrip = "(?:\\+([a-zA-Z0-9-]+(?:\\.[a-zA-Z0-9-]+)*))"

    /// A compiled `\s+` regex for splitting on whitespace runs.
    static let whitespace = try! NSRegularExpression(pattern: "\\s+")

    private static var cache: [Int: NSRegularExpression] = [:]
    private static let lock = NSLock()

    /// A compiled safe regex for the given token.
    static func re(_ name: String) -> NSRegularExpression {
        let index = t[name]!
        lock.lock()
        defer { lock.unlock() }
        if let cached = cache[index] { return cached }
        let regex = try! NSRegularExpression(pattern: safeSrc[index])
        cache[index] = regex
        return regex
    }

    /// The DoS-hardening transform from node-semver's `makeSafeRegex`.
    static func makeSafeRegex(_ value: String) -> String {
        var v = value
        v = v.replacingOccurrences(of: "\\s*", with: "\\s{0,256}")
        v = v.replacingOccurrences(of: "\\s+", with: "\\s{1,256}")
        v = v.replacingOccurrences(of: "\\d*", with: "\\d{0,256}")
        v = v.replacingOccurrences(of: "\\d+", with: "\\d{1,256}")
        v = v.replacingOccurrences(of: "[a-zA-Z0-9-]*", with: "[a-zA-Z0-9-]{0,250}")
        v = v.replacingOccurrences(of: "[a-zA-Z0-9-]+", with: "[a-zA-Z0-9-]{1,250}")
        return v
    }
}
