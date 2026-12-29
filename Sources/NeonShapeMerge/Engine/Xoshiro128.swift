import Foundation

struct Xoshiro128 {
    var state: [UInt32] = [0x12345678, 0x9ABCDEF0, 0xFEDCBA98, 0x76543210]

    private static func rotl(_ x: UInt32, _ k: Int) -> UInt32 {
        (x << k) | (x >> (32 - k))
    }

    private static func splitMix32(_ x: inout UInt32) -> UInt32 {
