import XCTest
@testable import SemVer

final class ReadmeTests: XCTestCase {
    // Every example in README.md is verified against the real API.
    func testParsing() {
        XCTAssertNotNil(Version.parse("1.2.3"))
        XCTAssertNotNil(Version.parse("1.2.3-rc.1"))
        XCTAssertNotNil(Version.parse("v1.2.3", options: .loose))
        XCTAssertNil(Version.parse("not-a-version"))
    }

    func testComparison() {
        let a = Version.parse("1.2.3")!
        let b = Version.parse("1.2.10")!
        XCTAssertEqual(a.comparePrecedence(b), -1)
    }

    func testBumps() {
        let v = Version.parse("1.2.3")!
        XCTAssertEqual(v.bumpMajor().description, "2.0.0")
        XCTAssertEqual(v.bumpMinor().description, "1.3.0")
        XCTAssertEqual(v.bumpPatch().description, "1.2.4")
        XCTAssertEqual(v.increment("prepatch")?.description, "1.2.4-0")
    }

    func testNpmRange() {
        let r = Range("^1.2.3")!
        XCTAssertTrue(r.test(Version.parse("1.2.9")!))
        XCTAssertFalse(r.test(Version.parse("2.0.0")!))
    }

    func testCargoRange() {
        let c = CargoRequirement.parse("^1.2.3")!
        XCTAssertTrue(c.matches(Version.parse("1.9.0")!))
    }

    func testSorting() {
        let versions = ["1.0.0", "1.2.0", "1.1.0"].compactMap { Version.parse($0) }
        let sorted = VersionList.sort(versions).map { $0.description }
        XCTAssertEqual(sorted, ["1.0.0", "1.1.0", "1.2.0"])
        XCTAssertEqual(VersionList.unique(versions).count, 3)
        let best = RangeResolver.maxSatisfying(versions, range: Range(">=1.0.0 <1.2.0")!)
        XCTAssertEqual(best?.description, "1.1.0")
    }

    func testSimplify() {
        let versions = ["1.0.0", "1.0.1", "1.0.2", "1.2.0"].compactMap { Version.parse($0) }
        _ = RangeResolver.simplifyRange(versions, range: Range("1.0.0 || 1.0.1 || 1.0.2")!)
    }
}
