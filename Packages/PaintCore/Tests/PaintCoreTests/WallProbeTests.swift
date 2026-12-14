import simd
import Testing
@testable import PaintCore

/// 「作りものの壁」の計測の段取り。原因を分けるための計測なので、
/// 段ごとに変えるものは 1 つだけ、という決まりをテストで守る。
struct WallProbeTests {
    @Test func eachStageChangesOnlyOneThing() {
        let stages = WallProbe.stages
        #expect(stages.count >= 6)
        #expect(stages.first?.count == 0, "最初は何も置かない段（基準）")
        for (before, after) in zip(stages, stages.dropFirst()) {
            var changes = 0
            if before.count != after.count { changes += 1 }
            if before.distance != after.distance { changes += 1 }
            if before.scale != after.scale { changes += 1 }
            if after.snapshot { changes += 1 }
            #expect(changes == 1, "\(before) → \(after)")
        }
    }

    @Test func stagesCoverCountDistanceScaleAndSnapshot() {
        let stages = WallProbe.stages
        #expect(Set(stages.map(\.count)).count >= 3)
        #expect(Set(stages.map(\.distance)).count >= 2)
        #expect(Set(stages.map(\.scale)).count >= 3)
        #expect(stages.filter(\.snapshot).count == 1)
        // 出荷する倍率を必ず含める。
        #expect(stages.contains { $0.scale == HitRecord.visualScalePerSize })
        // 最後は全部消して、戻るかを見る。
        #expect(stages.last?.count == 0)
    }

    /// 時計を最後まで進める: 各段を順番に 1 回ずつ通り、終わったら nil になり、その後も nil のまま。
    @Test func clockWalksEveryStageOnceThenEnds() {
        var seen: [Int] = []
        var t = 0.0
        let end = Double(WallProbe.stages.count) * WallProbe.stageSeconds
        while t < end + 30 {
            if let index = WallProbe.stageIndex(at: t) {
                if seen.last != index { seen.append(index) }
            } else {
                #expect(t >= end, "t=\(t) で終わっている")
            }
            t += 1.0 / 60
        }
        #expect(seen == Array(WallProbe.stages.indices))
        #expect(WallProbe.stageIndex(at: end - 0.001) == WallProbe.stages.count - 1)
        #expect(WallProbe.stageIndex(at: end) == nil)
        #expect(WallProbe.stageIndex(at: end + 1000) == nil)
        #expect(WallProbe.stageIndex(at: -1) == 0)
    }

    @Test func splatsStayInsideWallAndUnderDensityLimit() {
        let most = WallProbe.stages.map(\.count).max() ?? 0
        let splats = WallProbe.splats(count: most)
        #expect(splats.count == most)
        var density = SplatDensity()
        for s in splats {
            #expect(abs(s.x) <= WallProbe.side / 2 && abs(s.y) <= WallProbe.side / 2)
            #expect((0.12 ... 0.24).contains(s.size))
            // 遊びと同じ上限（10cm に 4 枚）に収まる並べ方にする。
            let admitted = density.admit(SIMD3(s.x, s.y, 0.05))
            #expect(admitted, "x=\(s.x) y=\(s.y)")
        }
    }

    /// 枚数を増やす段では、前の段の板はそのままで、足すだけにする（毎回同じ並び）。
    @Test func fewerSplatsAreAPrefixOfMore() {
        let small = WallProbe.splats(count: 100)
        let large = WallProbe.splats(count: 285)
        #expect(Array(large.prefix(100)) == small)
        #expect(WallProbe.splats(count: 285) == large)
        #expect(WallProbe.splats(count: 0).isEmpty)
    }

    @Test func logLineNamesTheStage() {
        let line = WallProbe.logLine(index: 2, stage: .init(count: 285, distance: 0.6, scale: 1.15, snapshot: true))
        #expect(line == "[RPW] stage=2 count=285 dist=0.60 scale=1.15 shot=1")
    }
}
