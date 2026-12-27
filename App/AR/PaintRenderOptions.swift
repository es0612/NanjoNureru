import CoreGraphics
import RealityKit

/// AR の画面にかける効果の選び方。
///
/// しぶき（光の影響を受けない塗り）に要らないものを切る。
/// 画像系のメモリが 1.9GB まで増える件の直しとして入れたが、実機で比べて効かなかった
/// （2026-12-27。効果を切った周 +1644MB・前の設定の周 +2156MB）。原因は別にある。
enum PaintRenderOptions {
    /// AR を描く細かさの上限（1 ポイントあたりのピクセル数）。文字やボタンには効かない。
    /// 3 倍の端末では、描く面積が 4/9 になる。画面の大きさで決まる作業場所なら、その分メモリも減る見込み（実機で未確認）。
    static let maxScale: CGFloat = 2

    /// 切っても、しぶきの見た目がほとんど変わらない見込みの効果。
    /// HDR は、切ると色が変わる恐れがあるので入れていない。
    static let unneeded: ARView.RenderOptions = [
        .disableMotionBlur, .disableDepthOfField, .disableCameraGrain,
        .disableGroundingShadows, .disableAREnvironmentLighting, .disablePersonOcclusion, .disableFaceMesh,
    ]

    /// 影を落とさず、受けもしない物にして返す。しぶきと弾は、必ずこれを通してから置く。
    ///
    /// 何もしないと、RealityKit が物ごとに影の画像（512x512 の束）を作り、しぶきが増えるほど積み上がって減らない。
    /// 実機の 1 周で、画像系のメモリの増え 795MB のうち 776MB がこの束だった（2026-12-27。影の画像だと見ているのは、
    /// 画像の形式からの照合）。画面全体の `disableGroundingShadows` では止まらない。
    @MainActor static func shadowless(_ entity: ModelEntity) -> ModelEntity {
        #if DEBUG
        // 計測用: 起動の合図 keepShadow で、直す前と同じ状態にして比べる。
        if DebugFlags.has("keepShadow") { return entity }
        #endif
        entity.components.set(GroundingShadowComponent(castsShadow: false, receivesShadow: false))
        entity.components.set(DynamicLightShadowComponent(castsShadow: false))
        return entity
    }

    /// 遊びで使う設定。base は、OS が端末に合わせて最初に入れた設定。
    static func options(base: ARView.RenderOptions) -> ARView.RenderOptions {
        base.union(unneeded)
    }
}
