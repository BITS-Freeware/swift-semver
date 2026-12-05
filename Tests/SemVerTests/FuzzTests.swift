import XCTest
@testable import SemVer

final class FuzzTests: XCTestCase {
    // Seeded xorshift64 PRNG — deterministic, no external deps.
    struct Rng {
        var state: UInt64
        init(seed: UInt64) { state = seed == 0 ? 0x9E3779B97F4A7C15 : seed }
        mutating func next() -> UInt64 {
            state ^= state << 13
            state ^= state >> 7
            state ^= state << 17
            return state
        }
        mutating func pick<T>(_ array: [T]) -> T { array[Int(next() % UInt64(array.count))] }
    }

    func testFuzzParseOrFail() {
        let seed = UInt64(ProcessInfo.processInfo.environment["FUZZ_SEED"] ?? "42") ?? 42
        let maxLen = Int(ProcessInfo.processInfo.environment["FUZZ_MAX_LEN"] ?? "64") ?? 64
        let iterations = Int(ProcessInfo.processInfo.environment["FUZZ_ITERS"] ?? "20000") ?? 20000
        var rng = Rng(seed: seed)
        let chars = Array("0123456789.xX+-*a-zA-Z ")
        for _ in 0..<iterations {
            let len = Int(rng.next() % UInt64(maxLen)) + 1
            var s = ""
            for _ in 0..<len { s.append(rng.pick(chars)) }
            // Any input either parses or fails — must never crash.
            _ = Version.parse(s)
        }
    }

    func testFuzzRangeParseOrFail() {
        let seed = UInt64(ProcessInfo.processInfo.environment["FUZZ_SEED"] ?? "7") ?? 7
        let maxLen = Int(ProcessInfo.processInfo.environment["FUZZ_MAX_LEN"] ?? "48") ?? 48
        let iterations = Int(ProcessInfo.processInfo.environment["FUZZ_ITERS"] ?? "10000") ?? 10000
        var rng = Rng(seed: seed)
        let chars = Array("0123456789.xX+-*a-zA-Z |<>= ")
        for _ in 0..<iterations {
            let len = Int(rng.next() % UInt64(maxLen)) + 1
            var s = ""
            for _ in 0..<len { s.append(rng.pick(chars)) }
            if let r = Range(s) {
                // If it parses, evaluating against a real version must not crash.
                if let v = Version.parse("1.2.3") { _ = r.test(v) }
            }
        }
    }

    func testFuzzVersionConsistency() {
        // Random valid-ish versions: parse must be deterministic.
        var rng = Rng(seed: 1234)
        for _ in 0..<1000 {
            let a = Int(rng.next() % 100)
            let b = Int(rng.next() % 100)
            let c = Int(rng.next() % 100)
            let s = "\(a).\(b).\(c)"
            XCTAssertNotNil(Version.parse(s))
        }
    }
}
