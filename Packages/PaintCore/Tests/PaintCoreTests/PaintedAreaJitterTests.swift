import simd
import Testing
@testable import PaintCore

/// 実機の当たり判定（特に推定の平面）は、毎回、面の向きと位置が少し揺れる。
/// 揺れても同じ面として重なりを数えないことを確かめる（最終レビューの Critical #1）。
struct PaintedAreaJitterTests {
    /// n を最大 maxDegrees だけ、ランダムな向きに傾ける。
    private func tilt(_ n: SIMD3<Float>, maxDegrees: Float, _ rng: inout SplitMix64) -> SIMD3<Float> {
        let helper: SIMD3<Float> = abs(n.y) < 0.9 ? [0, 1, 0] : [1, 0, 0]
        let u = simd_normalize(simd_cross(n, helper))
        let v = simd_cross(n, u)
        let angle = rng.float(in: 0 ... maxDegrees) * .pi / 180
        let around = rng.float(in: 0 ... (2 * .pi))
        return simd_normalize(n + (u * cos(around) + v * sin(around)) * tan(angle))
    }

    private func paintSameDiscWithJitter(normal: SIMD3<Float>, center: SIMD3<Float>, times: Int) -> Float {
        var rng = SplitMix64(seed: 7)
        var area = PaintedArea()
        for _ in 0 ..< times {
            let n = tilt(normal, maxDegrees: 1, &rng)
            let c = center + normal * rng.float(in: -0.005 ... 0.005)
            area.paintDisc(center: c, normal: n, radius: 0.3)
        }
        return area.squareMeters
    }

    @Test func sameDiscOnWallWithJitterCountsOnce() {
        let area = paintSameDiscWithJitter(normal: [0, 0, 1], center: [0.4, 1.3, -2.476], times: 100)
        #expect(abs(area / (.pi * 0.09) - 1) < 0.15, "area=\(area)")
    }

    @Test func sameDiscOnDiagonalWallWithJitterCountsOnce() {
        let n = simd_normalize(SIMD3<Float>(1, 0, 1))
        let area = paintSameDiscWithJitter(normal: n, center: [1.8, 1.2, 1.6], times: 100)
        #expect(abs(area / (.pi * 0.09) - 1) < 0.15, "area=\(area)")
    }

    @Test func rapidFireAtOneSpotStaysSmall() {
        // 置きっぱなしの連射: 10cm 四方に 720 発、向きは ±1° 揺れる。本当の面積は約 0.07m²。
        var rng = SplitMix64(seed: 11)
        var area = PaintedArea()
        let n: SIMD3<Float> = [0, 0, 1]
        for _ in 0 ..< 720 {
            let c = SIMD3<Float>(rng.float(in: -0.05 ... 0.05), 1.2 + rng.float(in: -0.05 ... 0.05), -2.476)
            area.paintDisc(center: c, normal: tilt(n, maxDegrees: 1, &rng), radius: rng.float(in: 0.048 ... 0.096))
        }
        #expect(area.squareMeters < 0.12, "area=\(area.squareMeters)")
    }

    /// 物や人に当たると、推定の平面の向きと奥行きは大きく揺れる（どれだけ揺れるかは、実機で未確認）。
    /// 同じ 10cm 四方を撃ち続けるかぎり、揺れの大きさに依らず、置きっぱなしの線（0.5m²）を越えないはず。
    /// 2026-12-14 の時点では、±12°・±8cm から越える（0.57 → 1.49 → 3.66m²）。
    /// 直すまでは「既知の不具合」として残す。直ったら withKnownIssue が失敗するので、そこで外す。
    @Test func rapidFireAtOneSpotStaysSmallUnderLargeJitter() {
        withKnownIssue("同じ面とみなす線（10°・5cm）を超える揺れで、同じ所を何度も数える（store-release-prep の Task 8.4）") {
            for (degrees, depth) in [(Float(5), Float(0.02)), (12, 0.02), (12, 0.08), (25, 0.08), (45, 0.15)] {
                var rng = SplitMix64(seed: 11)
                var area = PaintedArea()
                let n: SIMD3<Float> = [0, 0, 1]
                for _ in 0 ..< 600 {
                    let c = SIMD3<Float>(
                        rng.float(in: -0.05 ... 0.05), 1.2 + rng.float(in: -0.05 ... 0.05), -2.476 + rng.float(in: -depth ... depth)
                    )
                    area.paintDisc(center: c, normal: tilt(n, maxDegrees: degrees, &rng), radius: rng.float(in: 0.048 ... 0.096))
                }
                #expect(area.squareMeters < 0.5, "揺れ ±\(degrees)°・±\(depth)m で area=\(area.squareMeters)")
            }
        }
    }

    @Test func parallelSurfacesFarApartStaySeparate() {
        // 床と、30cm 上のテーブルの天板は別の面として足し合わせる。
        var area = PaintedArea()
        area.paintDisc(center: [0, 0, 0], normal: [0, 1, 0], radius: 0.3)
        let one = area.squareMeters
        area.paintDisc(center: [0, 0.3, 0], normal: [0, 1, 0], radius: 0.3)
        #expect(abs(area.squareMeters / (one * 2) - 1) < 0.05)
    }
}
