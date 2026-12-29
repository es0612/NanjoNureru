import Foundation
import Observation
import PaintCore
import simd

/// 画面と AR をつなぐゲームの状態。ロジックは PaintCore に任せる。
@Observable
final class GameModel {
    let store: BestScoreStore

    private(set) var round = Round()
    private(set) var area = PaintedArea()
    private(set) var splatCount = 0
    /// rank は記録一覧での今回の順位（10 位より下なら nil）。
    /// previousBest は、この回を記録する前のベスト（まだ無ければ 0）。
    private(set) var lastResult: (area: Float, isNewBest: Bool, rank: Int?, previousBest: Float)?

    /// 長押し中か（画面のボタンから）。
    var isFiring = false
    /// 照準の先に平面があるか（AR から毎フレーム）。
    var aimOnSurface = false
    /// カメラを許可していない（AR セッションが失敗した）。
    var cameraDenied = false
    /// ラウンドが終わった瞬間に 1 回呼ぶ（終了の音）。
    @ObservationIgnored var onFinish: (() -> Void)?

    /// 何周目か。もう一回のたびに増える（前の周に撃った弾を見分けるため）。
    private(set) var lap = 0
    /// 終わってからの時間。結果画面のボタンは 1 秒たってから受け付ける。
    private(set) var timeSinceFinish: TimeInterval = 0
    var acceptsResultInput: Bool { round.phase == .finished && timeSinceFinish >= 1 }

    private var trackingNormal = true
    private var appActive = true

    init(store: BestScoreStore = BestScoreStore()) {
        self.store = store
    }

    func tick(dt: TimeInterval) {
        let wasFinished = round.phase == .finished
        if wasFinished { timeSinceFinish += dt }
        round.advance(by: dt)
        guard !wasFinished, round.phase == .finished else { return }
        isFiring = false
        let painted = area.squareMeters
        let previousBest = store.best
        let isNewBest = store.record(painted)
        lastResult = (painted, isNewBest, store.history.rankOfLatest, previousBest)
        onFinish?()
    }

    /// 着弾を数える。プレイ中でない、または前の周に撃った弾なら、数えずに false を返す（しぶきも置かない）。
    @discardableResult
    func registerHit(center: SIMD3<Float>, normal: SIMD3<Float>, size: Float, lap: Int? = nil) -> Bool {
        guard round.acceptsHits, lap == nil || lap == self.lap else { return false }
        area.paintDisc(center: center, normal: normal, radius: size * HitRecord.countedRadiusPerSize)
        splatCount += 1
        return true
    }

    func surfacesChanged(planeCount: Int) {
        if planeCount == 0 {
            round.surfacesLost()
        } else {
            round.surfaceFound()
        }
    }

    func setTrackingNormal(_ normal: Bool) {
        trackingNormal = normal
        updatePause()
    }

    func setAppActive(_ active: Bool) {
        appActive = active
        // 裏に回ると指を離した合図が届かないことがあるので、発射を止める。
        if !active { isFiring = false }
        updatePause()
    }

    func start() {
        round.start()
        // 追跡が切れたまま押されたら、すぐ一時停止にする（追跡の変化の知らせは、変わったときにしか来ない）。
        updatePause()
    }

    /// もう一回: スキャンを飛ばして、すぐプレイ中にする。
    func restart() {
        area.reset()
        splatCount = 0
        lastResult = nil
        lap += 1
        timeSinceFinish = 0
        round.restart()
        round.start()
        updatePause()
    }

    private func updatePause() {
        if trackingNormal && appActive {
            round.resume()
        } else {
            // 追跡が一瞬途切れても、押したままなら戻ったときに撃ち続ける。
            round.pause()
        }
    }
}
