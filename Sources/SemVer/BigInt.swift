import Foundation

/// An arbitrary-precision non-negative integer, used for the numeric parts of a
/// version so that a part above `UInt64.max` still parses and compares correctly.
///
/// It stores the value as a big-endian array of base-2^32 limbs. It is a value
/// type and is `Sendable`.
public struct BigInt: Sendable, Hashable, CustomStringConvertible, CustomDebugStringConvertible {
    /// Big-endian limbs; the most significant limb is first and is never zero
    /// (except for the value zero, which is represented as an empty array).
    var limbs: [UInt32]

    public init() {
        limbs = []
    }

    /// Internal: creates a `BigInt` from big-endian limbs, normalizing leading
    /// zero limbs.
    init(limbs: [UInt32]) {
        var l = limbs
        while l.first == 0 && !l.isEmpty { l.removeFirst() }
        self.limbs = l
    }

    /// Creates a `BigInt` from a `UInt64`.
    public init(_ value: UInt64) {
        if value == 0 {
            limbs = []
        } else {
            var l = [UInt32(value >> 32), UInt32(value & 0xFFFFFFFF)]
            if l.last == 0 { l.removeLast() }
            if l.first == 0 { l.removeFirst() }
            limbs = l
        }
    }

    /// Creates a `BigInt` from a string of ASCII decimal digits. Returns `nil`
    /// if the string is empty or contains a non-digit.
    public init?(decimalString: String) {
        var result: [UInt32] = []
        for ch in decimalString {
            guard let digit = ch.wholeNumberValue, digit <= 9, ch.isASCII else { return nil }
            // result = result * 10 + digit
            var carry = UInt64(digit)
            for i in stride(from: result.count - 1, through: 0, by: -1) {
                let product = UInt64(result[i]) * 10 + carry
                result[i] = UInt32(product & 0xFFFFFFFF)
                carry = product >> 32
            }
            if carry > 0 { result.insert(UInt32(carry), at: 0) }
        }
        // Strip leading zero limbs.
        while result.first == 0 && !result.isEmpty { result.removeFirst() }
        limbs = result
    }

    public var isZero: Bool { limbs.isEmpty }

    /// The value as a `UInt64`, or `nil` if it does not fit.
    public var uint64Value: UInt64? {
        if limbs.count > 2 { return nil }
        if limbs.count == 2 { return (UInt64(limbs[0]) << 32) | UInt64(limbs[1]) }
        if limbs.count == 1 { return UInt64(limbs[0]) }
        return 0
    }

    public var description: String {
        if limbs.isEmpty { return "0" }
        if limbs.count == 1 { return String(limbs[0]) }
        // Repeatedly divide by 10, collecting decimal digits (least first).
        var digits: [Int] = []
        var n = limbs
        while !n.isEmpty {
            var carry: UInt64 = 0
            for i in 0..<n.count {
                let value = carry << 32 | UInt64(n[i])
                n[i] = UInt32(value / 10)
                carry = value % 10
            }
            digits.append(Int(carry))
            while n.first == 0 && !n.isEmpty { n.removeFirst() }
        }
        digits.reverse()
        return digits.map { String($0) }.joined()
    }

    public var debugDescription: String { description }

    /// Returns -1, 0 or 1 comparing `self` and `other`.
    public func compare(_ other: BigInt) -> Int {
        if limbs.count != other.limbs.count {
            return limbs.count < other.limbs.count ? -1 : 1
        }
        for i in 0..<limbs.count {
            if limbs[i] != other.limbs[i] {
                return limbs[i] < other.limbs[i] ? -1 : 1
            }
        }
        return 0
    }
}

extension BigInt: Comparable {
    public static func < (lhs: BigInt, rhs: BigInt) -> Bool { lhs.compare(rhs) < 0 }
    public static func == (lhs: BigInt, rhs: BigInt) -> Bool {
        lhs.limbs == rhs.limbs
    }
}
