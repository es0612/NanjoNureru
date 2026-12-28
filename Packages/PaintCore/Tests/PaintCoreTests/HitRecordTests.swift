import simd
import Testing
@testable import PaintCore

/// 実機の着弾 1 発ぶんの記録（Debug のログの [RPH] の行）。
/// 実機で取った着弾を Mac で数え直すために、書いた行をそのまま読み戻せることを確かめる。
struct HitRecordTests {
    private let sample = HitRecord(
        lap: 2, remaining: 41.25,
        position: [0.1234, -1.2, 2.5], normal: [0, 0.7071, 0.7071], camera: [0, 0.3, 0.1],
        size: 0.183, estimated: true, placed: false
    )

    @Test func lineRoundTrips() throws {
        let back = try #require(HitRecord(logLine: sample.logLine))
        #expect(back.lap == 2)
        #expect(abs(back.remaining - 41.25) < 0.01)
        #expect(simd_distance(back.position, sample.position) < 0.0002)
        #expect(simd_distance(back.normal, sample.normal) < 0.0002)
        #expect(simd_distance(back.camera, sample.camera) < 0.0002)
        #expect(abs(back.size - 0.183) < 0.0002)
        #expect(back.estimated)
        #expect(!back.placed)
    }

    @Test func lineWithConsolePrefixIsRead() {
        // Mac で取ったログは、行の頭に時刻やプロセス名が付くことがある。
        let line = "2026-12-14 11:02:03.456 RoomPaint[321:4567] " + sample.logLine
        #expect(HitRecord(logLine: line) != nil)
    }

    @Test func otherLinesAreIgnored() {
        #expect(HitRecord(logLine: "[RP] fps=60 splats=10 phase=playing remaining=30.0 area=0.20") == nil)
        #expect(HitRecord(logLine: "[RP] lap=1 done") == nil)
        #expect(HitRecord(logLine: "") == nil)
    }

    @Test func brokenLineIsIgnored() {
        // 欄が欠けた行・数字でない行は、読まずに捨てる（強制終了で行が途中で切れることがある）。
        #expect(HitRecord(logLine: "[RPH] lap=1 rem=10.00 x=0.1 y=0.2") == nil)
        #expect(HitRecord(logLine: sample.logLine.replacingOccurrences(of: "size=0.1830", with: "size=abc")) == nil)
    }

    @Test func countedRadiusFollowsSize() {
        #expect(abs(sample.countedRadius - 0.183 * 0.4) < 0.0001)
    }
}

struct PaintedAreaSurfaceCountTests {
    @Test func countsRegisteredSurfaces() {
        var area = PaintedArea()
        #expect(area.surfaceCount == 0)
        area.paintDisc(center: [0, 0, 0], normal: [0, 1, 0], radius: 0.3)
        area.paintDisc(center: [0.2, 0, 0.1], normal: [0, 1, 0], radius: 0.3)
        #expect(area.surfaceCount == 1)
        area.paintDisc(center: [0, 1, -2], normal: [0, 0, 1], radius: 0.3)
        #expect(area.surfaceCount == 2)
    }

    @Test func resetClearsSurfaces() {
        // 2 周目: 「もう一回」の後は、面の数も 0 から数え直す。
        var area = PaintedArea()
        area.paintDisc(center: [0, 0, 0], normal: [0, 1, 0], radius: 0.3)
        area.reset()
        #expect(area.surfaceCount == 0)
        area.paintDisc(center: [0, 1, -2], normal: [0, 0, 1], radius: 0.3)
        #expect(area.surfaceCount == 1)
    }
}
