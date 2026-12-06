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
    private(set) var lastResult: (area: Float, isNewBest: Bool)?

    /// 長押し中か（画面のボタンから）。
    var isFiring = false
    /// 照準の先に平面があるか（AR から毎フレーム）。
    var aimOnSurface = false
    /// カメラを許可していない（AR セッションが失敗した）。
    var cameraDenied = false
    /// ラウンドが終わった瞬間に 1 回呼ぶ（終了の音）。
    @ObservationIgnored var onFinish: (() -> Void)?

    private var trackingNormal = true
    private var appActive = true

    init(store: BestScoreStore = BestScoreStore()) {
        self.store = store
    }

    func tick(dt: TimeInterval) {
        let wasFinished = round.phase == .finished
        round.advance(by: dt)
        guard !wasFinished, round.phase == .finished else { return }
        isFiring = false
        let painted = area.squareMeters
        lastResult = (painted, store.record(painted))
        onFinish?()
    }

    /// 着弾を数える。プレイ中でなければ数えずに false を返す（しぶきも置かない）。
    @discardableResult
    func registerHit(center: SIMD3<Float>, normal: SIMD3<Float>, size: Float) -> Bool {
        guard round.acceptsHits else { return false }
        area.paintDisc(center: center, normal: normal, radius: size * 0.4)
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
    }

    /// もう一回: スキャンを飛ばして、すぐプレイ中にする。
    func restart() {
        area.reset()
        splatCount = 0
        lastResult = nil
        round.restart()
        round.start()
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
