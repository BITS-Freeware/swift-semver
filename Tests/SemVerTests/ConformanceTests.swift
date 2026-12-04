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

    /// Loads the set of expected-failure case ids.
    static func loadExpected() throws -> Set<String> {
        guard let url = expectedFile else {
            throw ConformanceError.missingExpectedFile
        }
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
        default:
            // Range kinds are not implemented until M2/M3.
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
}
