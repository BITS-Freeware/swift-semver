import XCTest
@testable import SemVer

final class VersionSmokeTests: XCTestCase {
    func testParseBasic() throws {
        let v = try Version.parseThrowing("1.2.3")
        XCTAssertEqual(v.major.uint64Value, 1)
        XCTAssertEqual(v.minor.uint64Value, 2)
        XCTAssertEqual(v.patch.uint64Value, 3)
        XCTAssertEqual(v.description, "1.2.3")
    }

    func testParsePrerelease() throws {
        let v = try Version.parseThrowing("1.0.0-alpha.1")
        XCTAssertEqual(v.prerelease, ["alpha", "1"])
        XCTAssertEqual(v.description, "1.0.0-alpha.1")
    }

    func testParseBuild() throws {
        let v = try Version.parseThrowing("1.2.3+build.5")
        XCTAssertEqual(v.build, ["build", "5"])
        XCTAssertEqual(v.description, "1.2.3+build.5")
    }

    func testInvalid() {
        XCTAssertNil(Version.parse("1.2"))
        XCTAssertNil(Version.parse("1.2.3.4"))
        XCTAssertNil(Version.parse("a.b.c"))
        XCTAssertNil(Version.parse("01.2.3"))
    }

    func testLoose() {
        // Strict accepts a leading 'v' but not whitespace or '='.
        XCTAssertEqual(Version.parse("v1.2.3")?.description, "1.2.3")
        XCTAssertNil(Version.parse(" 1.2.3"))
        XCTAssertNil(Version.parse("=1.2.3"))
        // Loose accepts leading v, =, and surrounding whitespace.
        XCTAssertEqual(Version.parse("v1.2.3", options: .loose)?.description, "1.2.3")
        XCTAssertEqual(Version.parse("=1.2.3", options: .loose)?.description, "1.2.3")
        XCTAssertEqual(Version.parse(" 1.2.3 ", options: .loose)?.description, "1.2.3")
    }

    func testPrecedence() {
        // SemVer spec order.
        let order = [
            "1.0.0-alpha", "1.0.0-alpha.1", "1.0.0-alpha.beta",
            "1.0.0-beta", "1.0.0-beta.2", "1.0.0-beta.11",
            "1.0.0-rc.1", "1.0.0",
        ].map { try! Version.parseThrowing($0) }
        for i in 0..<(order.count - 1) {
            XCTAssertTrue(order[i] < order[i + 1], "\(order[i]) should be < \(order[i+1])")
        }
    }

    func testBigInt() {
        let big = BigInt(decimalString: "9007199254740991")!
        XCTAssertEqual(big.uint64Value, 9007199254740991)
        let bigger = BigInt(decimalString: "18446744073709551616")! // 2^64
        XCTAssertNil(bigger.uint64Value)
        XCTAssertTrue(big < bigger)
        XCTAssertEqual(bigger.adding(1).description, "18446744073709551617")
    }

    func testBump() throws {
        XCTAssertEqual(try Version.parseThrowing("1.2.3").bumpMajor().description, "2.0.0")
        XCTAssertEqual(try Version.parseThrowing("1.2.3").bumpMinor().description, "1.3.0")
        XCTAssertEqual(try Version.parseThrowing("1.2.3").bumpPatch().description, "1.2.4")
        XCTAssertEqual(try Version.parseThrowing("1.2.3").bumpPrerelease().description, "1.2.3-0")
        XCTAssertEqual(try Version.parseThrowing("1.2.3-1").bumpPrerelease().description, "1.2.3-2")
    }
}
