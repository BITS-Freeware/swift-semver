import XCTest
@testable import SemVer

final class CargoRequirementTests: XCTestCase {
    func req(_ s: String) -> CargoRequirement { return CargoRequirement.parse(s)! }

    func testBareVersionIsCaret() {
        let r = req("0.1.2")
        XCTAssertEqual(r.description, "^0.1.2")
        XCTAssertTrue(r.matches(Version(major: 0, minor: 1, patch: 2)))
        XCTAssertFalse(r.matches(Version(major: 0, minor: 1, patch: 1)))
        XCTAssertFalse(r.matches(Version(major: 0, minor: 2, patch: 0)))
    }

    func testTildeMismatchSemantics() {
        let r = req("~0.1.2")
        XCTAssertEqual(r.description, "~0.1.2")
        XCTAssertTrue(r.matches(Version(major: 0, minor: 1, patch: 2)))
        XCTAssertTrue(r.matches(Version(major: 0, minor: 1, patch: 3)))
        XCTAssertFalse(r.matches(Version(major: 0, minor: 2, patch: 0)))
    }

    func testGreaterThanMajorOnly() {
        let r = req(">1")
        XCTAssertTrue(r.matches(Version(major: 2, minor: 0, patch: 0)))
        XCTAssertFalse(r.matches(Version(major: 1, minor: 9, patch: 0)))
        XCTAssertEqual(r.description, ">1")
    }

    func testLessThanPatchAbsent() {
        let r = req("<1")
        XCTAssertTrue(r.matches(Version(major: 0, minor: 9, patch: 9)))
        XCTAssertFalse(r.matches(Version(major: 1, minor: 0, patch: 0)))
        XCTAssertEqual(r.description, "<1")
    }

    func testUnknownWhenNoMinor() {
        // ">1.0" should only require major > 1 OR (major == 1 and minor > 0)?
        // Per Cargo semantics: >1.0 means major >1, or major==1 and minor>0.
        let r = req(">1.0")
        XCTAssertTrue(r.matches(Version(major: 2, minor: 0, patch: 0)))
        XCTAssertTrue(r.matches(Version(major: 1, minor: 1, patch: 0)))
        XCTAssertFalse(r.matches(Version(major: 1, minor: 0, patch: 5)))
    }

    func testStar() {
        let r = req("*")
        XCTAssertTrue(r.isStar)
        XCTAssertTrue(r.matches(Version(major: 0, minor: 0, patch: 0)))
        XCTAssertTrue(r.matches(Version(major: 10, minor: 10, patch: 10)))
    }

    func testWildcardMajor() {
        let r = req("1.*")
        XCTAssertTrue(r.matches(Version(major: 1, minor: 5, patch: 5)))
        XCTAssertFalse(r.matches(Version(major: 2, minor: 0, patch: 0)))
    }

    func testWildcardMinor() {
        let r = req("1.2.*")
        XCTAssertTrue(r.matches(Version(major: 1, minor: 2, patch: 99)))
        XCTAssertFalse(r.matches(Version(major: 1, minor: 3, patch: 0)))
    }

    func testPrereleaseOnRequirement() {
        let r = req("0.5.1-alpha3")
        XCTAssertTrue(r.matches(Version(major: 0, minor: 5, patch: 1, prerelease: ["alpha3"])))
        XCTAssertFalse(r.matches(Version(major: 0, minor: 5, patch: 1, prerelease: ["alpha1"])))
    }

    func testPreCompatibleRejection() {
        // prerelease in version must be compatible with requirement
        let r = req("0.1.0")
        XCTAssertFalse(r.matches(Version(major: 0, minor: 1, patch: 0, prerelease: ["alpha"])))
    }

    func testCommaSeparated() {
        let r = req("> 0.0.9, <= 2.5.3")
        XCTAssertTrue(r.matches(Version(major: 0, minor: 0, patch: 10)))
        XCTAssertTrue(r.matches(Version(major: 2, minor: 5, patch: 3)))
        XCTAssertFalse(r.matches(Version(major: 0, minor: 0, patch: 8)))
        XCTAssertFalse(r.matches(Version(major: 2, minor: 5, patch: 4)))
    }

    func testParseEmpty() {
        XCTAssertNil(CargoRequirement.parse(""))
        XCTAssertNil(CargoRequirement.parse(" "))
    }

    func testParseError() {
        XCTAssertNil(CargoRequirement.parse("> 1.2.3,"))
    }
}
