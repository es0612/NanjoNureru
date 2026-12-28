import simd
import Testing
@testable import PaintCore

struct PaintedAreaTests {
    private func relativeError(_ value: Float, _ truth: Float) -> Float { abs(value / truth - 1) }

    @Test func floorDiscMatchesCircleArea() {
        var a = PaintedArea()
        a.paintDisc(center: [0, 0, 0], normal: [0, 1, 0], radius: 0.5)
        #expect(relativeError(a.squareMeters, .pi * 0.25) < 0.10)
    }

    @Test func diagonalWallDiscMatchesCircleArea() {
        var a = PaintedArea()
        let n = simd_normalize(SIMD3<Float>(1, 0, 1))
        a.paintDisc(center: [0.3, 1.2, -0.7], normal: n, radius: 0.5)
        #expect(relativeError(a.squareMeters, .pi * 0.25) < 0.10)
    }

    @Test func paintingSameDiscTwiceDoesNotCountTwice() {
        var a = PaintedArea()
        a.paintDisc(center: [0, 0, 0], normal: [0, 1, 0], radius: 0.3)
        let once = a.squareMeters
        a.paintDisc(center: [0, 0, 0], normal: [0, 1, 0], radius: 0.3)
        #expect(a.squareMeters == once)
    }

    @Test func twoSeparateDiscsAddUp() {
        var a = PaintedArea()
        a.paintDisc(center: [0, 0, 0], normal: [0, 1, 0], radius: 0.3)
        let one = a.squareMeters
        a.paintDisc(center: [2, 0, 0], normal: [0, 1, 0], radius: 0.3)
        #expect(relativeError(a.squareMeters, one * 2) < 0.05)
    }

    @Test func manySmallSplatsOnRotatedWallMatchUnionArea() {
        // 0.6rad 回った壁に、半径 0.048〜0.096m のしぶきを 300 個置く（固定シード）。
        var rng = SplitMix64(seed: 42)
        let angle: Float = 0.6
        let n = simd_normalize(SIMD3<Float>(cos(angle), 0, sin(angle)))
        let u = simd_normalize(simd_cross(n, [0, 1, 0]))
        let v = simd_cross(n, u)
        let origin = SIMD3<Float>(0.2, 1.0, 0.4)
        var discs: [(a: Float, b: Float, r: Float)] = []
        var area = PaintedArea()
        for _ in 0 ..< 300 {
            let d = (a: rng.float(in: -1 ... 1), b: rng.float(in: -0.6 ... 0.6), r: rng.float(in: 0.048 ... 0.096))
            discs.append(d)
            area.paintDisc(center: origin + u * d.a + v * d.b, normal: n, radius: d.r)
        }
        // 本当の面積: 壁の面の上を 1cm 間隔でたどり、どれかの円に入る点を数える。
        let step: Float = 0.01
        var hits = 0
        var a: Float = -1.2
        while a <= 1.2 {
            var b: Float = -0.8
            while b <= 0.8 {
                if discs.contains(where: { ($0.a - a) * ($0.a - a) + ($0.b - b) * ($0.b - b) <= $0.r * $0.r }) { hits += 1 }
                b += step
            }
            a += step
        }
        let truth = Float(hits) * step * step
        #expect(relativeError(area.squareMeters, truth) < 0.10)
    }

    @Test func resetClearsArea() {
        var a = PaintedArea()
        a.paintDisc(center: [0, 0, 0], normal: [0, 1, 0], radius: 0.3)
        a.reset()
        #expect(a.squareMeters == 0)
    }
}

/// テスト用の再現できる乱数。
struct SplitMix64 {
    private var state: UInt64
    init(seed: UInt64) { state = seed }
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }

    mutating func float(in range: ClosedRange<Float>) -> Float {
        let unit = Float(next() >> 40) / Float(1 << 24)
        return range.lowerBound + (range.upperBound - range.lowerBound) * unit
    }
}
