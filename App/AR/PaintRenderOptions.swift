import RealityKit

/// AR の画面にかける効果の選び方。
///
/// しぶき（光の影響を受けない塗り）に要らないものを切る。
/// 画像系のメモリが 1.9GB まで増える件の直しとして入れたが、実機で比べて効かなかった
/// （2026-12-27。効果を切った周 +1644MB・前の設定の周 +2156MB）。原因は別にある。
enum PaintRenderOptions {
    /// 切っても、しぶきの見た目がほとんど変わらない見込みの効果。
    /// HDR は、切ると色が変わる恐れがあるので入れていない。
    static let unneeded: ARView.RenderOptions = [
        .disableMotionBlur, .disableDepthOfField, .disableCameraGrain,
        .disableGroundingShadows, .disableAREnvironmentLighting, .disablePersonOcclusion, .disableFaceMesh,
    ]

    /// 遊びで使う設定。base は、OS が端末に合わせて最初に入れた設定。
    static func options(base: ARView.RenderOptions) -> ARView.RenderOptions {
        base.union(unneeded)
    }
}
