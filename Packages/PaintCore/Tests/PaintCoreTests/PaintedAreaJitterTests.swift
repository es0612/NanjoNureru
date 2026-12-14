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

    /// 同じ 10cm 四方に 600 発。向きを maxDegrees まで、奥行きを ±depth まで揺らす。
    private func rapidFire(maxDegrees: Float, depth: Float, into area: inout PaintedArea, seed: UInt64 = 11) {
        var rng = SplitMix64(seed: seed)
        let n: SIMD3<Float> = [0, 0, 1]
        for _ in 0 ..< 600 {
            let c = SIMD3<Float>(
                rng.float(in: -0.05 ... 0.05), 1.2 + rng.float(in: -0.05 ... 0.05), -2.476 + rng.float(in: -depth ... depth)
            )
            area.paintDisc(center: c, normal: tilt(n, maxDegrees: maxDegrees, &rng), radius: rng.float(in: 0.048 ... 0.096))
        }
    }

    /// 推定の平面に当たると、同じ所でも向きが大きく揺れる。
    /// 2026-12-14 の実機: 69 発が 7 か所（10cm 以内）に固まっているのに、向きは最大 80° 違い、
    /// 27 の別々の面として 0.54m² 数えられた（1 周の合計は 0.81m²）。
    /// 塗り済みの所に当たったのなら、向きがどれだけ違って見えても、面積は増え続けないはず。
    /// 本当の面積は約 0.07m²。最初に登録した面が大きく傾いていると、その面から 5cm より離れた着弾が
    /// 2 枚目の面になるので、約 2 倍（0.15m²）までは許す（直す前は ±80° で 3.28m²）。
    @Test func sameSpotWithAnyTiltCountsOnce() {
        for degrees: Float in [12, 25, 45, 80] {
            var area = PaintedArea()
            rapidFire(maxDegrees: degrees, depth: 0.01, into: &area)
            #expect(area.squareMeters < 0.15, "向きの揺れ ±\(degrees)° で area=\(area.squareMeters)")
        }
    }

    /// 奥行きも揺れる場合。離れた奥行きは別の場所なので、いくらか増えるのは許す。
    /// それでも、置きっぱなしの線（0.5m²。make judge-log と同じ）は越えない。
    @Test func rapidFireAtOneSpotStaysUnderStationaryLineWithDepthJitter() {
        for (degrees, depth) in [(Float(5), Float(0.02)), (12, 0.02), (12, 0.08), (25, 0.08), (45, 0.15)] {
            var area = PaintedArea()
            rapidFire(maxDegrees: degrees, depth: depth, into: &area)
            #expect(area.squareMeters < 0.5, "揺れ ±\(degrees)°・±\(depth)m で area=\(area.squareMeters)")
        }
    }

    @Test func smallJitterOnFlatSurfaceCountsAsBefore() {
        // 平らな床での揺れ（±5°・±2cm）は、これまでと同じ数字（1m 四方の測り方を変えないため）。
        var area = PaintedArea()
        rapidFire(maxDegrees: 5, depth: 0.02, into: &area)
        #expect(abs(area.squareMeters - 0.0726) < 0.002, "area=\(area.squareMeters)")
    }

    @Test func tiltedHitOnPaintedSpotDoesNotAddSurface() {
        var area = PaintedArea()
        area.paintDisc(center: [0, 0, 0], normal: [0, 1, 0], radius: 0.08)
        let once = area.squareMeters
        // 同じ所に、60° 傾いた向きで当たる（推定の平面）。
        area.paintDisc(center: [0.01, 0.005, 0], normal: simd_normalize(SIMD3<Float>(0.87, 0.5, 0)), radius: 0.08)
        #expect(area.surfaceCount == 1)
        #expect(area.squareMeters < once * 1.3, "area=\(area.squareMeters) once=\(once)")
    }

    @Test func floorAndWallAtCornerBothCount() {
        // 床と、それに接する壁を 1m 四方ずつ塗る。別々に塗って足したのと同じ（角で目減りしない）。
        var rng = SplitMix64(seed: 3)
        var corner = PaintedArea(), floor = PaintedArea(), wall = PaintedArea()
        for _ in 0 ..< 4000 {
            let f = SIMD3<Float>(rng.float(in: 0 ... 1), 0, rng.float(in: 0 ... 1))
            let w = SIMD3<Float>(rng.float(in: 0 ... 1), rng.float(in: 0 ... 1), 0)
            corner.paintDisc(center: f, normal: [0, 1, 0], radius: 0.07)
            corner.paintDisc(center: w, normal: [0, 0, 1], radius: 0.07)
            floor.paintDisc(center: f, normal: [0, 1, 0], radius: 0.07)
            wall.paintDisc(center: w, normal: [0, 0, 1], radius: 0.07)
        }
        let separate = floor.squareMeters + wall.squareMeters
        #expect(abs(corner.squareMeters / separate - 1) < 0.03, "corner=\(corner.squareMeters) separate=\(separate)")
    }

    /// 足した決まりは、当たる順番で結果が変わりうる。床を塗り切ってから壁（その逆も）でも、
    /// 別々に塗った合計から減るのは、境目の 5cm の帯（1m × 5cm = 0.05m²、全体の約 2%）まで。
    @Test func floorThenWallLosesAtMostTheSeam() {
        var rng = SplitMix64(seed: 3)
        var floorHits: [SIMD3<Float>] = [], wallHits: [SIMD3<Float>] = []
        for _ in 0 ..< 4000 {
            floorHits.append([rng.float(in: 0 ... 1), 0, rng.float(in: 0 ... 1)])
            wallHits.append([rng.float(in: 0 ... 1), rng.float(in: 0 ... 1), 0])
        }
        var floor = PaintedArea(), wall = PaintedArea(), floorFirst = PaintedArea(), wallFirst = PaintedArea()
        for c in floorHits { floor.paintDisc(center: c, normal: [0, 1, 0], radius: 0.07) }
        for c in wallHits { wall.paintDisc(center: c, normal: [0, 0, 1], radius: 0.07) }
        for c in floorHits { floorFirst.paintDisc(center: c, normal: [0, 1, 0], radius: 0.07) }
        for c in wallHits { floorFirst.paintDisc(center: c, normal: [0, 0, 1], radius: 0.07) }
        for c in wallHits { wallFirst.paintDisc(center: c, normal: [0, 0, 1], radius: 0.07) }
        for c in floorHits { wallFirst.paintDisc(center: c, normal: [0, 1, 0], radius: 0.07) }
        let separate = floor.squareMeters + wall.squareMeters
        for (name, area) in [("床が先", floorFirst.squareMeters), ("壁が先", wallFirst.squareMeters)] {
            #expect(area <= separate + 0.001, "\(name): area=\(area) separate=\(separate)")
            #expect(area >= separate - 0.05, "\(name): area=\(area) separate=\(separate)")
        }
    }

    /// 最初の 1 発が大きく傾いた向き（推定の平面）で、その後は同じ 10cm 四方に平らに 600 発。
    /// 600 発は全部、最初の傾いた面に寄るので、増えはしない。傾いた面に落とすと広がりが縮むので、
    /// 平らに数えたとき（0.073m²）より少なく出る（80° で 0.053m²）。減るのは 4 割まで。
    /// 10cm 四方より広く塗れば、傾いた面から 5cm より離れた着弾が正しい向きの面を登録し、そこからは今までどおり数える。
    @Test func tiltedFirstHitDoesNotInflateAndLosesLittle() {
        var flat = PaintedArea()
        rapidFire(maxDegrees: 1, depth: 0.005, into: &flat)
        for degrees: Float in [30, 50, 80] {
            var area = PaintedArea()
            let tilted = simd_normalize(SIMD3<Float>(sin(degrees * .pi / 180), 0, cos(degrees * .pi / 180)))
            area.paintDisc(center: [0, 1.2, -2.476], normal: tilted, radius: 0.096)
            rapidFire(maxDegrees: 1, depth: 0.005, into: &area)
            #expect(area.squareMeters <= flat.squareMeters + 0.03, "最初が \(degrees)°: area=\(area.squareMeters) flat=\(flat.squareMeters)")
            #expect(area.squareMeters >= flat.squareMeters * 0.6, "最初が \(degrees)°: area=\(area.squareMeters) flat=\(flat.squareMeters)")
        }
    }

    @Test func wallAboveFloorIsNotAbsorbedByFloor() {
        var area = PaintedArea()
        area.paintDisc(center: [0, 0, 0.1], normal: [0, 1, 0], radius: 0.08)
        let floorOnly = area.squareMeters
        // 床から 20cm 上の壁。床の塗り済みの所からは離れているので、別の面として足す。
        area.paintDisc(center: [0, 0.2, 0], normal: [0, 0, 1], radius: 0.08)
        #expect(area.surfaceCount == 2)
        #expect(abs(area.squareMeters / (floorOnly * 2) - 1) < 0.1)
    }

    @Test func secondLapAfterResetCountsLikeNew() {
        // 「もう一回」の後の 2 周目は、新品と同じ数字になる（塗り済みの記録を持ち越さない）。
        var fresh = PaintedArea()
        rapidFire(maxDegrees: 45, depth: 0.08, into: &fresh, seed: 5)
        var reused = PaintedArea()
        rapidFire(maxDegrees: 80, depth: 0.15, into: &reused, seed: 9)
        reused.reset()
        rapidFire(maxDegrees: 45, depth: 0.08, into: &reused, seed: 5)
        // 足す順番で端数が変わるので、ぴったり同じではなく、差で見る。
        #expect(abs(reused.squareMeters - fresh.squareMeters) < 0.0001)
        #expect(reused.surfaceCount == fresh.surfaceCount)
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
