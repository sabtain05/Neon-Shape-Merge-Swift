import Foundation

struct Xoshiro128 {
    var state: [UInt32] = [0x12345678, 0x9ABCDEF0, 0xFEDCBA98, 0x76543210]

    private static func rotl(_ x: UInt32, _ k: Int) -> UInt32 {
        (x << k) | (x >> (32 - k))
    }

    private static func splitMix32(_ x: inout UInt32) -> UInt32 {
        x = x &+ 0x9E3779B9
        var z = x
        z = (z ^ (z >> 16)) &* 0x85EBCA6B
        z = (z ^ (z >> 13)) &* 0xC2B2AE35
        return z ^ (z >> 16)
    }

    mutating func seed(_ seedValue: UInt32) {
        var x = seedValue
        for i in 0..<4 {
            state[i] = Self.splitMix32(&x)
        }
    }

    mutating func nextUInt32() -> UInt32 {
        let res = Self.rotl(state[0] &+ state[3], 7) &+ state[0]
        let t = state[1] << 9
        state[2] ^= state[0]
        state[3] ^= state[1]
        state[1] ^= state[2]
        state[0] ^= state[3]
        state[2] ^= t
        state[3] = Self.rotl(state[3], 11)
        return res
    }

    mutating func nextInt(in range: ClosedRange<Int>) -> Int {
        let span = UInt32(range.upperBound - range.lowerBound + 1)
        return range.lowerBound + Int(nextUInt32() % span)
    }
}

func utcDateSeed(date: Date = Date()) -> Int {
    var cal = Calendar(identifier: .gregorian)
    cal.timeZone = TimeZone(secondsFromGMT: 0)!
    let comps = cal.dateComponents([.year, .month, .day], from: date)
    let y = comps.year ?? 2026
    let m = comps.month ?? 1
    let d = comps.day ?? 1
    return y * 10000 + m * 100 + d
}
