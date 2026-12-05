import XCTest
import Foundation
@testable import SemVer

/// Loads the node-semver conformance fixtures and runs every case.
///
/// A case is identified as `<file>:<index>` (e.g. `valid-versions:3`). The set
/// of failing cases must exactly match `expected-failures.txt`: the harness
/// fails if a case not listed there fails (a real regression) or if a listed
/// case now passes (the list must shrink). This makes the list only ever
/// shrink, never silently skip a case.
enum Conformance {
    /// All fixture files, in a fixed order.
    static let files: [String] = [
        "valid-versions.json",
        "invalid-versions.json",
        "comparisons.json",
        "equality.json",
        "increments.json",
        "truncations.json",
        "range-parse.json",
        "range-include.json",
        "range-exclude.json",
        "range-intersection.json",
        "comparator-intersection.json",
        "version-gt-range.json",
        "version-lt-range.json",
        "version-not-gt-range.json",
        "version-not-lt-range.json",
    ]

    /// The directory the fixtures were copied into.
    static var fixtureDir: URL? {
        Bundle.module.url(forResource: "node-semver", withExtension: nil)
    }

    static var expectedFile: URL? {
        Bundle.module.url(forResource: "expected-failures.txt", withExtension: nil)
    }

    /// Loads and decodes a fixture file into its kind and rows.
    static func load(_ name: String) throws -> (kind: String, rows: [[Any]]) {
        guard let dir = fixtureDir else {
            throw ConformanceError.missingFixtureDir
        }
        let url = dir.appendingPathComponent(name)
        let data = try Data(contentsOf: url)
        guard let obj = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let kind = obj["kind"] as? String,
              let rows = obj["rows"] as? [[Any]] else {
            throw ConformanceError.badFixture(name)
        }
        return (kind, rows)
    }

    /// Loads the set of expected-failure case ids from the bundle resource.
    static func loadExpected() throws -> Set<String> {
        guard let url = expectedFile else {
            throw ConformanceError.missingExpectedFile
        }
        return try loadExpected(from: url)
    }

    /// Loads the set of expected-failure case ids from a file on disk.
    static func loadExpected(from url: URL) throws -> Set<String> {
        let text = try String(contentsOf: url, encoding: .utf8)
        var set = Set<String>()
        for line in text.split(whereSeparator: \.isNewline) {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.isEmpty || trimmed.hasPrefix("#") { continue }
            // The case id is everything before the first tab or space; the
            // rest is the reason.
            let id = trimmed.split(whereSeparator: { $0 == " " || $0 == "\t" }).first.map(String.init) ?? trimmed
            set.insert(id)
        }
        return set
    }

    /// Computes the sorted list of currently-failing case ids across all
    /// fixtures. Used by the regenerate test to rewrite the baseline.
    static func computeFailing() throws -> [String] {
        var failing: [String] = []
        for file in files {
            let (kind, rows) = try load(file)
            for (i, row) in rows.enumerated() {
                if !evaluate(kind: kind, row: row) {
                    failing.append("\(file):\(i)")
                }
            }
        }
        return failing.sorted()
    }

    /// Evaluates one case. Returns true if it passes.
    static func evaluate(kind: String, row: [Any]) -> Bool {
        switch kind {
        case "valid":
            return evalValid(row)
        case "invalid":
            return evalInvalid(row)
        case "comparisons":
            return evalComparisons(row)
        case "equality":
            return evalEquality(row)
        case "increments":
            return evalIncrements(row)
        case "truncations":
            return evalTruncations(row)
        case "range-parse":
            return evalRangeParse(row)
        case "range-include":
            return evalRangeInclude(row)
        case "range-exclude":
            return evalRangeExclude(row)
        case "range-intersection":
            return evalRangeIntersection(row)
        case "comparator-intersection":
            return evalComparatorIntersection(row)
        case "version-gt-range":
            return evalVersionGtRange(row)
        case "version-lt-range":
            return evalVersionLtRange(row)
        case "version-not-gt-range":
            return evalVersionNotGtRange(row)
        case "version-not-lt-range":
            return evalVersionNotLtRange(row)
        default:
            return false
        }
    }

    // MARK: - Version kinds

    private static func evalValid(_ row: [Any]) -> Bool {
        guard row.count >= 6, let text = row[0] as? String else { return false }
        guard let v = Version.parse(text, options: .loose) else { return false }
        guard v.major == bigInt(row[1]), v.minor == bigInt(row[2]), v.patch == bigInt(row[3]) else {
            return false
        }
        return v.prerelease == stringArray(row[4]) && v.build == stringArray(row[5])
    }

    private static func evalInvalid(_ row: [Any]) -> Bool {
        guard row.count >= 2 else { return false }
        // A non-string value (regexp, object) is invalid by definition.
        guard let text = row[0] as? String else { return true }
        // It must be rejected in both strict and loose mode.
        return Version.parse(text, options: .strict) == nil
            && Version.parse(text, options: .loose) == nil
    }

    private static func evalComparisons(_ row: [Any]) -> Bool {
        guard row.count >= 2,
              let a = row[0] as? String, let b = row[1] as? String,
              let va = Version.parse(a, options: .loose),
              let vb = Version.parse(b, options: .loose) else {
            return false
        }
        return va.comparePrecedence(vb) > 0
    }

    private static func evalEquality(_ row: [Any]) -> Bool {
        guard row.count >= 2,
              let a = row[0] as? String, let b = row[1] as? String,
              let va = Version.parse(a, options: .loose),
              let vb = Version.parse(b, options: .loose) else {
            return false
        }
        // node-semver equality ignores build metadata.
        return va == vb
    }

    private static func evalIncrements(_ row: [Any]) -> Bool {
        guard row.count >= 3,
              let text = row[0] as? String, let inc = row[1] as? String else {
            return false
        }
        let expected = row[2]
        // node-semver's `functions/inc.js` wrapper: if `options` (row[3]) is a
        // string, it is actually the `identifier` argument and `options`
        // defaults to strict. Otherwise `options` is the loose flag.
        var identifier: String? = nil
        var loose = false
        if row.count >= 4 {
            if let s = row[3] as? String {
                identifier = s
            } else {
                loose = (row[3] as? Bool) == true
            }
        }
        // The explicit `identifier` (row[4]) overrides the shifted one.
        if row.count >= 5, let s = row[4] as? String {
            identifier = s
        }
        // `identifierBase` (row[5]) keeps its real type: null/undefined,
        // false, a number, or a string.
        var identifierBase = IdentifierBase.absent
        if row.count >= 6 {
            switch row[5] {
            case is NSNull:
                identifierBase = .absent
            case let b as Bool:
                identifierBase = b ? .number(1) : .jsFalse
            case let n as Int:
                identifierBase = .number(n)
            case let s as String:
                identifierBase = .string(s)
            default:
                identifierBase = .absent
            }
        }
        guard let v = Version.parse(text, options: loose ? .loose : .strict) else {
            // An unparseable input must yield a null result.
            return isNil(expected)
        }
        guard let result = v.increment(inc, identifier: identifier,
                                       identifierBase: identifierBase,
                                       loose: loose) else {
            return isNil(expected)
        }
        guard let expText = expected as? String else { return false }
        return result.description == expText
    }

    private static func evalTruncations(_ row: [Any]) -> Bool {
        guard row.count >= 3,
              let text = row[0] as? String, let type = row[1] as? String else {
            return false
        }
        let expected = row[2]
        guard let v = Version.parse(text, options: .loose) else {
            return isNil(expected)
        }
        guard let result = v.truncate(type) else {
            return isNil(expected)
        }
        guard let expText = expected as? String else { return false }
        return result.description == expText
    }

    // MARK: - Range kinds

    /// node-semver treats any truthy value (number, non-empty string) as true.
    static func isTruthy(_ any: Any?) -> Bool {
        guard let a = any, !(a is NSNull) else { return false }
        if let b = a as? Bool { return b }
        if let n = a as? NSNumber { return n.boolValue }
        if let s = a as? String { return !s.isEmpty }
        return true
    }


    /// node-semver `parseOptions`: a non-object (e.g. `true`) means loose.
    static func parseOptions(_ any: Any) -> ParseOptions {
        if let dict = any as? [String: Any] {
            let loose = isTruthy(dict["loose"])
            let includePrerelease = isTruthy(dict["includePrerelease"])
            return ParseOptions(loose: loose, includePrerelease: includePrerelease)
        }
        if (any as? Bool) == true {
            return .loose
        }
        return .strict
    }

    private static func evalRangeParse(_ row: [Any]) -> Bool {
        guard row.count >= 2, let range = row[0] as? String else { return false }
        let options = row.count >= 3 ? parseOptions(row[2]) : .strict
        let expect = row[1]
        if isNil(expect) {
            // Invalid range: must not parse.
            return Range(range, options: options) == nil
        }
        guard let expText = expect as? String else { return false }
        guard let r = Range(range, options: options) else { return false }
        // The fixture's canonical column is validRange(range, options), which
        // returns `new Range(range, options).range || '*'` — i.e. `*` for the
        // any-range, whose `.range` is `''`. Apply that normalization.
        let canonical = r.formatted.isEmpty ? "*" : r.formatted
        guard canonical == expText else { return false }
        // Parsing the canonical text must yield the same canonical result.
        guard let r2 = Range(expText, options: ParseOptions(loose: options.loose,
                                                            includePrerelease: r.includePrerelease)) else {
            return false
        }
        let canonical2 = r2.formatted.isEmpty ? "*" : r2.formatted
        return canonical2 == canonical
    }

    private static func evalRangeInclude(_ row: [Any]) -> Bool {
        guard row.count >= 2, let range = row[0] as? String, let ver = row[1] as? String else {
            return false
        }
        let options = row.count >= 3 ? parseOptions(row[2]) : .strict
        guard let r = Range(range, options: options),
              let v = Version.parse(ver, options: options) else { return false }
        return r.test(v)
    }

    private static func evalRangeExclude(_ row: [Any]) -> Bool {
        guard row.count >= 2, let range = row[0] as? String else { return false }
        let options = row.count >= 3 ? parseOptions(row[2]) : .strict
        guard let r = Range(range, options: options) else { return false }
        // node-semver returns false (excluded) for unparsable versions.
        guard let ver = row[1] as? String, let v = Version.parse(ver, options: options) else {
            return true
        }
        return !r.test(v)
    }

    private static func evalRangeIntersection(_ row: [Any]) -> Bool {
        guard row.count >= 3, let r0 = row[0] as? String, let r1 = row[1] as? String,
              let expect = row[2] as? Bool else { return false }
        guard let range0 = Range(r0), let range1 = Range(r1) else { return false }
        return range0.intersects(range1) == expect && range1.intersects(range0) == expect
    }

    private static func evalComparatorIntersection(_ row: [Any]) -> Bool {
        guard row.count >= 3, let c0 = row[0] as? String, let c1 = row[1] as? String,
              let expect = row[2] as? Bool else { return false }
        let includePrerelease = row.count >= 4 && (row[3] as? Bool) == true
        let options = ParseOptions(includePrerelease: includePrerelease)
        guard let comp0 = Comparator.parse(c0), let comp1 = Comparator.parse(c1) else {
            return false
        }
        return comp0.intersects(comp1, options: options) == expect
            && comp1.intersects(comp0, options: options) == expect
    }

    private static func evalVersionGtRange(_ row: [Any]) -> Bool {
        guard row.count >= 2, let range = row[0] as? String, let ver = row[1] as? String else {
            return false
        }
        let options = row.count >= 3 ? parseOptions(row[2]) : .strict
        guard let r = Range(range, options: options),
              let v = Version.parse(ver, options: options) else { return false }
        return r.gtr(v)
    }

    private static func evalVersionLtRange(_ row: [Any]) -> Bool {
        guard row.count >= 2, let range = row[0] as? String, let ver = row[1] as? String else {
            return false
        }
        let options = row.count >= 3 ? parseOptions(row[2]) : .strict
        guard let r = Range(range, options: options),
              let v = Version.parse(ver, options: options) else { return false }
        return r.ltr(v)
    }

    private static func evalVersionNotGtRange(_ row: [Any]) -> Bool {
        guard row.count >= 2, let range = row[0] as? String, let ver = row[1] as? String else {
            return false
        }
        let options = row.count >= 3 ? parseOptions(row[2]) : .strict
        guard let r = Range(range, options: options),
              let v = Version.parse(ver, options: options) else { return false }
        return !r.gtr(v)
    }

    private static func evalVersionNotLtRange(_ row: [Any]) -> Bool {
        guard row.count >= 2, let range = row[0] as? String, let ver = row[1] as? String else {
            return false
        }
        let options = row.count >= 3 ? parseOptions(row[2]) : .strict
        guard let r = Range(range, options: options),
              let v = Version.parse(ver, options: options) else { return false }
        return !r.ltr(v)
    }

    // MARK: - Helpers

    private static func isNil(_ any: Any) -> Bool {
        any is NSNull
    }

    private static func bigInt(_ any: Any) -> BigInt {
        if let n = any as? NSNumber { return BigInt(n.uint64Value) }
        if let i = any as? Int { return BigInt(UInt64(i)) }
        return BigInt()
    }

    private static func stringArray(_ any: Any) -> [String] {
        guard let arr = any as? [Any] else { return [] }
        return arr.map {
            if let s = $0 as? String { return s }
            if let n = $0 as? NSNumber { return n.stringValue }
            return ""
        }
    }
}

enum ConformanceError: Error {
    case missingFixtureDir
    case badFixture(String)
    case missingExpectedFile
}

final class ConformanceTests: XCTestCase {
    func testConformance() throws {
        let expected = try Conformance.loadExpected()
        var failing: [String] = []
        var unexpectedPass: [String] = []
        var total = 0

        for file in Conformance.files {
            let (kind, rows) = try Conformance.load(file)
            for (i, row) in rows.enumerated() {
                total += 1
                let id = "\(file):\(i)"
                let pass = Conformance.evaluate(kind: kind, row: row)
                if pass {
                    if expected.contains(id) {
                        unexpectedPass.append(id)
                    }
                } else {
                    failing.append(id)
                }
            }
        }

        // A listed case that now passes means the list must shrink.
        if !unexpectedPass.isEmpty {
            XCTFail("Cases listed in expected-failures.txt now pass (remove them): \(unexpectedPass.sorted())")
        }
        // A case not listed that fails is a real failure.
        let unlisted = failing.filter { !expected.contains($0) }
        if !unlisted.isEmpty {
            XCTFail("Cases failing but not in expected-failures.txt: \(unlisted.sorted())")
        }
        // The failing set must exactly match the expected set.
        XCTAssertEqual(Set(failing), expected,
                       "expected-failures.txt does not match the actual failing set")
        print("Conformance: \(total) cases, \(failing.count) expected failures, " +
              "\(total - failing.count) passing.")
    }

    /// Regenerates `expected-failures.txt` from the current failing set.
    ///
    /// Gated behind `SEMVER_REGENERATE=1` so it never runs in CI or a normal
    /// `swift test`. The path to the source baseline is taken from
    /// `SEMVER_BASELINE_PATH`. The new set must be a subset of the old one:
    /// the list only ever shrinks, so a growth is a real regression and
    /// aborts the rewrite.
    func testRegenerateBaseline() throws {
        guard ProcessInfo.processInfo.environment["SEMVER_REGENERATE"] == "1" else {
            throw XCTSkip("set SEMVER_REGENERATE=1 to rewrite the baseline")
        }
        let path = ProcessInfo.processInfo.environment["SEMVER_BASELINE_PATH"]
        guard let path else {
            XCTFail("SEMVER_BASELINE_PATH must point at expected-failures.txt")
            return
        }
        let url = URL(fileURLWithPath: path)
        let old = try Conformance.loadExpected(from: url)
        let failing = try Conformance.computeFailing()
        let grown = Set(failing).subtracting(old)
        if !grown.isEmpty {
            XCTFail("baseline would grow (new failures): \(grown.sorted())")
            return
        }
        let header = """
        # Expected conformance failures.

        # One case per line: "<file>.json:<index>\t<reason>".

        # The harness fails if a listed case starts passing (the list must shrink)
        # or if an unlisted case fails. This list only ever shrinks.

        """
        let body = failing.map { "\($0)\tunclassified" }.joined(separator: "\n") + "\n"
        try (header + body).write(to: url, atomically: true, encoding: .utf8)
        print("Regenerated \(path): \(old.count) -> \(failing.count) expected failures.")
    }
}
