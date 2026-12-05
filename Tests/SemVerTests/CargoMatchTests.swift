import XCTest
@testable import SemVer

final class CargoMatchTests: XCTestCase {
    // MARK: - Crate-derived conformance
    // Loads Tests/Conformance/cargo-semver/requirements.json and asserts each row.
    func testCrateRequirements() throws {
        guard let dir = Bundle.module.url(forResource: "cargo-semver", withExtension: nil) else {
            XCTFail("cargo-semver fixtures missing")
            return
        }
        let url = dir.appendingPathComponent("requirements.json")
        let data = try Data(contentsOf: url)
        let rows = try JSONSerialization.jsonObject(with: data) as! [[String: Any]]
        var matchCount = 0
        var noMatchCount = 0
        for row in rows {
            let req = row["req"] as! String
            let parsed = CargoRequirement.parse(req)
            XCTAssertNotNil(parsed, "requirement failed to parse: \(req)")
            guard let parsed else { continue }
            for s in row["matches"] as! [String] {
                matchCount += 1
                XCTAssertTrue(parsed.matches(Version.parse(s)!), "\(req) should match \(s)")
            }
            for s in row["doesNotMatch"] as! [String] {
                noMatchCount += 1
                XCTAssertFalse(parsed.matches(Version.parse(s)!), "\(req) should not match \(s)")
            }
        }
        print("Conformance (cargo-semver): \(rows.count) requirements, \(matchCount) match cases, \(noMatchCount) no-match cases")
    }

    func v(_ s: String) -> Version {
        Version.parse(s)!
    }
    func matches(_ req: String, _ s: String) -> Bool {
        CargoRequirement.parse(req)!.matches(v(s))
    }
    func check(_ req: String, _ all: [String], _ none: [String]) {
        for s in all { XCTAssertTrue(matches(req, s), "\(req) should match \(s)") }
        for s in none { XCTAssertFalse(matches(req, s), "\(req) should not match \(s)") }
    }

    func testBasic() {
        check("1.0.0", ["1.0.0","1.1.0","1.0.1"], ["0.9.9","0.10.0","0.1.0","1.0.0-pre","1.0.1-pre"])
    }
    func testExact() {
        check("=1.0.0", ["1.0.0"], ["1.0.1","0.9.9","0.10.0","0.1.0","1.0.0-pre"])
        check("=0.9.0", ["0.9.0"], ["0.9.1","1.9.0","0.0.9","0.9.0-pre"])
        check("=0.0.2", ["0.0.2"], ["0.0.1","0.0.3","0.0.2-pre"])
        check("=0.1.0-beta2.a", ["0.1.0-beta2.a"], ["0.9.1","0.1.0","0.1.1-beta2.a","0.1.0-beta2"])
        check("=0.1.0+meta", ["0.1.0","0.1.0+meta","0.1.0+any"], [])
    }
    func testGreaterThan() {
        check(">= 1.0.0", ["1.0.0","2.0.0"], ["0.1.0","0.0.1","1.0.0-pre","2.0.0-pre"])
        check(">= 2.1.0-alpha2", ["2.1.0-alpha2","2.1.0-alpha3","2.1.0","3.0.0"],
              ["2.0.0","2.1.0-alpha1","2.0.0-alpha2","3.0.0-alpha2"])
    }
    func testLessThan() {
        check("< 1.0.0", ["0.1.0","0.0.1"], ["1.0.0","1.0.0-beta","1.0.1","0.9.9-alpha"])
        check("<= 2.1.0-alpha2", ["2.1.0-alpha2","2.1.0-alpha1","2.0.0","1.0.0"],
              ["2.1.0","2.2.0-alpha1","2.0.0-alpha2","1.0.0-alpha2"])
        check(">1.0.0-alpha, <1.0.0", ["1.0.0-beta"], [])
        check(">1.0.0-alpha, <1.0", [], ["1.0.0-beta"])
        check(">1.0.0-alpha, <1", [], ["1.0.0-beta"])
    }
    func testMultiple() {
        check("> 0.0.9, <= 2.5.3", ["0.0.10","1.0.0","2.5.3"], ["0.0.8","2.5.4"])
        check("0.3.0, 0.4.0", [], ["0.0.8","0.3.0","0.4.0"])
        check("<= 0.2.0, >= 0.5.0", [], ["0.0.8","0.3.0","0.5.1"])
        check("0.1.0, 0.1.4, 0.1.6", ["0.1.6","0.1.9"], ["0.1.0","0.1.4","0.2.0"])
        check(">=0.5.1-alpha3, <0.6",
              ["0.5.1-alpha3","0.5.1-alpha4","0.5.1-beta","0.5.1","0.5.5"],
              ["0.5.1-alpha1","0.5.2-alpha3","0.5.5-pre","0.5.0-pre","0.6.0","0.6.0-pre"])
    }
    func testTilde() {
        check("~1", ["1.0.0","1.0.1","1.1.1"], ["0.9.1","2.9.0","0.0.9"])
        check("~1.2", ["1.2.0","1.2.1"], ["1.1.1","1.3.0","0.0.9"])
        check("~1.2.2", ["1.2.2","1.2.4"], ["1.2.1","1.9.0","1.0.9","2.0.1","0.1.3"])
        check("~1.2.3-beta.2", ["1.2.3","1.2.4","1.2.3-beta.2","1.2.3-beta.4"],
              ["1.3.3","1.1.4","1.2.3-beta.1","1.2.4-beta.2"])
    }
    func testCaret() {
        check("^1", ["1.1.2","1.1.0","1.2.1","1.0.1"], ["0.9.1","2.9.0","0.1.4","1.0.0-beta1","0.1.0-alpha","1.0.1-pre"])
        check("^1.1", ["1.1.2","1.1.0","1.2.1"], ["0.9.1","2.9.0","1.0.1","0.1.4"])
        check("^1.1.2", ["1.1.2","1.1.4","1.2.1"], ["0.9.1","2.9.0","1.1.1","0.0.1","1.1.2-alpha1","1.1.3-alpha1","2.9.0-alpha1"])
        check("^0.1.2", ["0.1.2","0.1.4"], ["0.9.1","2.9.0","1.1.1","0.0.1","0.1.2-beta","0.1.3-alpha","0.2.0-pre"])
        check("^0.5.1-alpha3", ["0.5.1-alpha3","0.5.1-alpha4","0.5.1-beta","0.5.1","0.5.5"],
              ["0.5.1-alpha1","0.5.2-alpha3","0.5.5-pre","0.5.0-pre","0.6.0"])
        check("^0.0.2", ["0.0.2"], ["0.9.1","2.9.0","1.1.1","0.0.1","0.1.4"])
        check("^0.0", ["0.0.2","0.0.0"], ["0.9.1","2.9.0","1.1.1","0.1.4"])
        check("^0", ["0.9.1","0.0.2","0.0.0"], ["2.9.0","1.1.1"])
        check("^1.4.2-beta.5", ["1.4.2","1.4.3","1.4.2-beta.5","1.4.2-beta.6","1.4.2-c"],
              ["0.9.9","2.0.0","1.4.2-alpha","1.4.2-beta.4","1.4.3-beta.5"])
    }
    func testWildcard() {
        check("*", ["0.9.1","2.9.0","0.0.9","1.0.1","1.1.1"], ["1.0.0-pre"])
        check("1.*", ["1.2.0","1.2.1","1.1.1","1.3.0"], ["0.0.9","1.2.0-pre"])
        check("1.2.*", ["1.2.0","1.2.2","1.2.4"], ["1.9.0","1.0.9","2.0.1","0.1.3","1.2.2-pre"])
    }
    func testPre() {
        check("=2.1.1-really.0", ["2.1.1-really.0"], [])
    }
}
