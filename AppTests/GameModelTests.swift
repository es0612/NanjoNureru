import Foundation
import PaintCore
import Testing
@testable import RoomPaint

struct GameModelTests {
    private func testStore() -> BestScoreStore {
        let name = "test-\(UUID().uuidString)"
        let d = UserDefaults(suiteName: name)!
        d.removePersistentDomain(forName: name)
        return BestScoreStore(defaults: d)
    }

    private func playingModel() -> GameModel {
        let m = GameModel(store: testStore())
        m.surfacesChanged(planeCount: 1)
        m.start()
        return m
    }

    @Test func hitsAfterFinishAreIgnored() {
        let m = playingModel()
        m.tick(dt: 60)
        #expect(!m.registerHit(center: .zero, normal: [0, 1, 0], size: 0.2))
        #expect(m.splatCount == 0)
        #expect(m.area.squareMeters == 0)
    }

    @Test func hitsWhilePausedAreIgnored() {
        let m = playingModel()
        m.setTrackingNormal(false)
        #expect(m.round.phase == .paused)
        #expect(!m.registerHit(center: .zero, normal: [0, 1, 0], size: 0.2))
        #expect(m.splatCount == 0)
    }

    @Test func resumesOnlyWhenTrackingAndAppAreBothBack() {
        let m = playingModel()
        m.setAppActive(false)
        m.setTrackingNormal(false)
        m.setAppActive(true)
        #expect(m.round.phase == .paused)
        m.setTrackingNormal(true)
        #expect(m.round.phase == .playing)
        m.tick(dt: 60)
        #expect(m.round.phase == .finished)
    }

    @Test func holdingFireSurvivesATrackingBlip() {
        let m = playingModel()
        m.isFiring = true
        m.setTrackingNormal(false)
        m.setTrackingNormal(true)
        #expect(m.round.phase == .playing)
        #expect(m.isFiring)
    }

    @Test func leavingTheAppStopsFiring() {
        let m = playingModel()
        m.isFiring = true
        m.setAppActive(false)
        m.setAppActive(true)
        #expect(!m.isFiring)
    }

    @Test func finishCallsOnFinishOnce() {
        let m = playingModel()
        var calls = 0
        m.onFinish = { calls += 1 }
        m.tick(dt: 60)
        m.tick(dt: 1)
        #expect(calls == 1)
    }

    @MainActor @Test func soundPlayerPlaysEverySound() {
        let player = SoundPlayer()
        #expect(player.play(.shot))
        #expect(player.play(.splat))
        #expect(player.play(.finish))
    }

    /// 連射（1 秒に十数回）で画面が止まらないよう、1 回の play は 2ms 以内（AVAudioPlayer では約 21ms だった）。
    @MainActor @Test func playIsCheapEnoughForRapidFire() {
        let player = SoundPlayer()
        player.play(.splat)
        let start = Date()
        for _ in 0 ..< 120 { player.play(.splat) }
        let ms = Date().timeIntervalSince(start) * 1000 / 120
        #expect(ms < 2, "play() avg \(ms) ms")
    }

    @Test func startWhileTrackingLimitedStaysPausedUntilTrackingReturns() {
        let m = GameModel(store: testStore())
        m.surfacesChanged(planeCount: 1)
        m.setTrackingNormal(false)
        m.start()
        #expect(m.round.phase == .paused)
        m.tick(dt: 10)
        #expect(m.round.remaining == 60)
        m.setTrackingNormal(true)
        #expect(m.round.phase == .playing)
        m.tick(dt: 60)
        #expect(m.round.phase == .finished)
    }

    @Test func restartWhileTrackingLimitedStaysPaused() {
        let m = playingModel()
        m.tick(dt: 60)
        m.setTrackingNormal(false)
        m.restart()
        #expect(m.round.phase == .paused)
        m.setTrackingNormal(true)
        m.tick(dt: 60)
        #expect(m.round.phase == .finished)
    }

    /// タイムアップの瞬間のタップで結果画面のボタンが押されないよう、終わってから 1 秒は受け付けない。
    @Test func resultInputOpensOneSecondAfterFinish() {
        let m = playingModel()
        m.tick(dt: 60)
        #expect(!m.acceptsResultInput)
        m.tick(dt: 0.5)
        #expect(!m.acceptsResultInput)
        m.tick(dt: 0.6)
        #expect(m.acceptsResultInput)
        m.restart()
        m.tick(dt: 60)
        #expect(!m.acceptsResultInput)
    }

    /// 前の周に撃って、もう一回の後に着いた弾は数えない。
    @Test func hitsFromThePreviousLapAreIgnored() {
        let m = playingModel()
        let oldLap = m.lap
        m.tick(dt: 60)
        m.restart()
        #expect(!m.registerHit(center: .zero, normal: [0, 1, 0], size: 0.2, lap: oldLap))
        #expect(m.registerHit(center: .zero, normal: [0, 1, 0], size: 0.2, lap: m.lap))
        #expect(m.splatCount == 1)
    }

    @Test func finishRecordsResultOnce() {
        let m = playingModel()
        #expect(m.registerHit(center: .zero, normal: [0, 1, 0], size: 0.2))
        m.tick(dt: 60)
        m.tick(dt: 1)
        #expect(m.lastResult?.isNewBest == true)
        #expect((m.lastResult?.area ?? 0) > 0)
        #expect(m.store.playCount == 1)
    }

    @Test func restartClearsForSecondLap() {
        let m = playingModel()
        m.registerHit(center: .zero, normal: [0, 1, 0], size: 0.2)
        m.tick(dt: 60)
        m.restart()
        #expect(m.splatCount == 0)
        #expect(m.area.squareMeters == 0)
        #expect(m.lastResult == nil)
        #expect(m.round.phase == .playing)
        #expect(m.round.remaining == 60)
        m.tick(dt: 60)
        #expect(m.round.phase == .finished)
        #expect(m.store.playCount == 2)
    }

    /// 数える円（半径 = 大きさ × 0.4）に対して、見える芯が小さすぎると、
    /// 数えたのにペンキが見えない所が残り、狙っても隙間が埋まらない（2026-12-14 の実機: 見えない所 6.3%）。
    /// 見える芯は、数える円の 7 割以上にする（1.0 倍のときは 6.5 割だった）。
    /// 8 割を超える大きさ（1.3 倍 = 8.5 割）は、実機でオーナーが「大きすぎる」と答えたので、上は 8 割まで。
    @Test func visibleCoreIsCloseToCountedDisc() {
        let core = Float(SplatPattern.bodyRatio) * HitRecord.visualScalePerSize
        #expect(core >= HitRecord.countedRadiusPerSize * 0.7, "core=\(core)")
        #expect(core <= HitRecord.countedRadiusPerSize * 0.8, "core=\(core)")
    }

    @MainActor @Test func splatResourcesBuildEveryColorAndPattern() throws {
        let r = try SplatResources()
        #expect(r.splatMaterials.count == 4)
        #expect(r.splatMaterials.allSatisfy { $0.count == 4 })
        #expect(r.ballMaterials.count == 4)
    }

    /// 1 ラウンドに 1 件だけ記録し、結果 → もう一回 → 結果の 2 周目にも順位が付く。
    @Test func eachFinishedRoundIsRecordedOnceWithRank() {
        let m = playingModel()
        m.registerHit(center: .zero, normal: [0, 1, 0], size: 0.2)
        m.tick(dt: 60)
        m.tick(dt: 2)
        #expect(m.store.history.records.count == 1)
        #expect(m.lastResult?.rank == 1)
        m.restart()
        m.tick(dt: 60) // 2 周目は 1 発も当てない
        #expect(m.store.history.records.count == 2)
        #expect(m.lastResult?.rank == 2)
        #expect(m.lastResult?.isNewBest == false)
        #expect(m.store.history.ranking.first?.area == m.store.best)
    }

    /// 結果画面で「まえの ベスト」と比べられるよう、記録する前のベストを残す。
    @Test func resultKeepsThePreviousBest() {
        let m = playingModel()
        m.registerHit(center: .zero, normal: [0, 1, 0], size: 0.2)
        m.tick(dt: 60)
        let first = m.lastResult?.area ?? 0
        #expect(first > 0)
        #expect(m.lastResult?.previousBest == 0)
        m.restart()
        m.registerHit(center: .zero, normal: [0, 1, 0], size: 0.2)
        m.registerHit(center: [1, 0, 0], normal: [0, 1, 0], size: 0.2)
        m.tick(dt: 60)
        #expect(m.lastResult?.isNewBest == true)
        #expect(m.lastResult?.previousBest == first)
    }
}
