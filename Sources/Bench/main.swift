import Foundation
import SemVer

// Benchmark: parse N versions and evaluate 100k ranges against 1k candidates.
// Usage: swift run Bench [parseCount] [rangeCount] [candidates]
let args = CommandLine.arguments
let parseCount = args.count > 1 ? Int(args[1]) ?? 1_000_000 : 1_000_000
let rangeCount = args.count > 2 ? Int(args[2]) ?? 100_000 : 100_000
let candidates = args.count > 3 ? Int(args[3]) ?? 1_000 : 1_000
let quick = args.contains("--quick")
let parseN = quick ? 10_000 : parseCount
let rangeN = quick ? 1_000 : rangeCount

let versions: [Version] = (0..<candidates).compactMap { i in
    Version.parse("1.\(i % 20).\(i % 10)", options: .strict)
} ?? []
let ranges: [Range] = (0..<rangeN).compactMap { i in
    let lo = i % 20
    let hi = (lo + 5) % 20
    return Range(">=1.\(lo).0 <1.\(hi).0")
}

// Parse benchmark
let parseStart = Date()
var parsed = 0
for i in 0..<parseN {
    let s = "1.\(i % 20).\(i % 10)"
    if Version.parse(s) != nil { parsed += 1 }
}
let parseMs = Date().timeIntervalSince(parseStart) * 1000

// Range-evaluation benchmark
let evalStart = Date()
var matched = 0
for i in 0..<rangeN {
    let range = ranges[i % ranges.count]
    let version = versions[i % versions.count]
    if range.test(version) { matched += 1 }
}
let evalMs = Date().timeIntervalSince(evalStart) * 1000

print("parse:      \(parseN) versions in \(String(format: "%.1f", parseMs)) ms (\(parsed) ok)")
print("evaluate:   \(rangeN) ranges x \(candidates) candidates in \(String(format: "%.1f", evalMs)) ms (\(matched) matched)")
