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
            if after.sway { changes += 1 }
            #expect(changes == 1, "\(before) → \(after)")
        }
    }

    @Test func stagesCoverCountDistanceScaleAndSnapshot() {
        let stages = WallProbe.stages
        #expect(Set(stages.map(\.count)).count >= 3)
        #expect(Set(stages.map(\.distance)).count >= 2)
        #expect(Set(stages.map(\.scale)).count >= 3)
        #expect(stages.filter(\.snapshot).count == 1)
        // 実機で重くなった場面は、どれもカメラが動いていた。壁を左右に揺らす段を 1 つ入れる。
        #expect(stages.filter(\.sway).count == 1)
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
        #expect(line == "[RPW] stage=2 count=285 dist=0.60 scale=1.15 shot=1 sway=0")
        let swaying = WallProbe.logLine(index: 6, stage: .init(count: 285, distance: 0.6, scale: 1.15, sway: true))
        #expect(swaying == "[RPW] stage=6 count=285 dist=0.60 scale=1.15 shot=0 sway=1")
    }

    /// 段が替わるときに、アプリが触ってよいものは 1 つだけ（全部を作り直すと、作り直しの重さと混ざる）。
    @Test func stepTouchesOnlyWhatChanged() {
        let stages = WallProbe.stages
        #expect(WallProbe.step(from: nil, to: stages[0]) == .init(add: 0 ..< 0, removeAll: false, rescale: false, move: true))
        for (before, after) in zip(stages, stages.dropFirst()) {
            let step = WallProbe.step(from: before, to: after)
            var touched = 0
            if !step.add.isEmpty { touched += 1 }
            if step.removeAll { touched += 1 }
            if step.rescale { touched += 1 }
            if step.move { touched += 1 }
            if after.snapshot || after.sway {
                #expect(touched == 0, "撮影と揺らす段では、板に触らない: \(after)")
            } else {
                #expect(touched == 1, "\(before) → \(after): \(step)")
            }
            if after.count > before.count {
                #expect(step.add == before.count ..< after.count)
            }
            #expect(step.rescale == (before.scale != after.scale))
            #expect(step.move == (before.distance != after.distance))
        }
        #expect(WallProbe.step(from: stages[stages.count - 2], to: stages[stages.count - 1]).removeAll)
    }

    /// 揺らす幅は ±10cm で、行って戻る。時計を 1 段ぶん進めて、端から端まで動き、段の頭では真ん中にいる。
    @Test func swayMovesTenCentimetersAndComesBack() {
        var lowest: Float = 0, highest: Float = 0
        var t = 0.0
        while t < WallProbe.stageSeconds {
            let x = WallProbe.swayOffset(at: t)
            lowest = min(lowest, x)
            highest = max(highest, x)
            t += 1.0 / 60
        }
        #expect(abs(highest - 0.1) < 0.002 && abs(lowest + 0.1) < 0.002)
        #expect(WallProbe.swayOffset(at: 0) == 0)
    }
}
