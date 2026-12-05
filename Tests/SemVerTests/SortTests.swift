import XCTest
@testable import SemVer

final class SortTests: XCTestCase {
    private func v(_ s: String) -> Version { XCTAssertNotNil(Version.parse(s), "parse \(s)"); return Version.parse(s)! }

    func testSort() {
        let out = VersionList.sort([v("2.0.0"), v("1.0.0"), v("1.0.3")])
        XCTAssertEqual(out.map { $0.description }, ["1.0.0", "1.0.3", "2.0.0"])
    }

    func testRsort() {
        let out = VersionList.rsort([v("1.0.0"), v("2.0.0")])
        XCTAssertEqual(out.map { $0.description }, ["2.0.0", "1.0.0"])
    }

    func testDedup() {
        let out = VersionList.dedup([v("1.0.0"), v("1.0.0"), v("2.0.0")])
        XCTAssertEqual(out.count, 2)
    }

    func testUnique() {
        let out = VersionList.unique([v("2.0.0"), v("1.0.0"), v("1.0.0")])
        XCTAssertEqual(out.map { $0.description }, ["1.0.0", "2.0.0"])
    }

    func testMaxSatisfying() {
        let versions = ["1.0.0", "1.5.0", "2.0.0"].map { v($0) }
        let range = Range(">=1.2.0")!
        XCTAssertEqual(RangeResolver.maxSatisfying(versions, range: range).map { $0.description }, "2.0.0")
    }

    func testMinSatisfying() {
        let versions = ["1.0.0", "1.5.0", "2.0.0"].map { v($0) }
        let range = Range(">=1.2.0")!
        XCTAssertEqual(RangeResolver.minSatisfying(versions, range: range).map { $0.description }, "1.5.0")
    }

    func testSimplifyRangeX() {
        let versions = ["1.0.0", "1.0.1", "1.0.2", "1.0.3", "1.0.4", "1.1.0", "1.2.0", "2.0.0", "3.0.0"].map { v($0) }
        let range = Range("1.x")!
        XCTAssertEqual(RangeResolver.simplifyRange(versions, range: range), "1.x")
    }

    func testSimplifyRangeEqualToOriginal() {
        let versions = ["1.0.0","1.0.1","1.0.2","1.0.3","1.0.4","1.1.0","1.2.0","2.0.0","3.0.0"].map { v($0) }
        let range = Range("1.0.0 || 1.0.1 || 1.0.2 || 1.0.3 || 1.0.4")!
        XCTAssertEqual(RangeResolver.simplifyRange(versions, range: range), "<=1.0.4")
    }

    func testSimplifyRangeGTE() {
        let versions = ["1.0.0","1.1.0","2.0.0","2.1.0","2.2.0","2.3.0","3.0.0","3.1.0","3.2.0","3.3.0"].map { v($0) }
        let range = Range(">=3.0.0 <3.1.0")!
        XCTAssertEqual(RangeResolver.simplifyRange(versions, range: range), "3.0.0")
    }

    func testSimplifyRangeOpenEnded() {
        let versions = ["1.0.0","1.1.0","2.0.0","2.1.0","2.2.0","2.3.0","3.0.0","3.1.0","3.2.0","3.3.0"].map { v($0) }
        let range = Range("3.0.0 || 3.1 || 3.2 || 3.3")!
        XCTAssertEqual(RangeResolver.simplifyRange(versions, range: range), ">=3.0.0")
    }

    func testSimplifyRangeStar() {
        let versions = ["1.0.0","1.5.0","2.0.0","2.5.0","3.0.0","3.5.0"].map { v($0) }
        let range = Range("1 || 2 || 3")!
        XCTAssertEqual(RangeResolver.simplifyRange(versions, range: range), "*")
    }

    func testSimplifyRangeHyphen() {
        let versions = ["2.0.0","2.1.0","2.1.1","2.1.2","2.2.0","2.2.1","2.2.2","2.3.0","2.3.1","3.0.0"].map { v($0) }
        let range = Range("2.1 || 2.2 || 2.3")!
        XCTAssertEqual(RangeResolver.simplifyRange(versions, range: range), "2.1.0 - 2.3.1")
    }
}
