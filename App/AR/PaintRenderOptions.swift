import RealityKit

/// AR の画面にかける効果の選び方。
///
/// 実機で画像系のメモリが 1.9GB まで増えた（2026-12-14）。ログを読み直すと、大きなメモリは、
/// しぶきか弾が置かれている間だけ確保され、消えると返っていた（2026-12-22）。
/// 仮想の物にだけかかる効果が候補なので、しぶき（光の影響を受けない塗り）に要らないものを切る。
/// 効いたかどうかは、実機で fxCompare の 2 周を比べるまで未確認。
enum PaintRenderOptions {
    /// 切っても、しぶきの見た目がほとんど変わらない見込みの効果。
    /// HDR は、切ると色が変わる恐れがあるので入れていない。
    static let unneeded: ARView.RenderOptions = [
        .disableMotionBlur, .disableDepthOfField, .disableCameraGrain,
        .disableGroundingShadows, .disableAREnvironmentLighting, .disablePersonOcclusion, .disableFaceMesh,
    ]

    /// その周に使う設定。base は、OS が端末に合わせて最初に入れた設定。
    /// compare（計測の起動）のときだけ、2 周目から前の設定（base とモーションブラーなし）に戻す。
    static func options(base: ARView.RenderOptions, lap: Int, compare: Bool) -> ARView.RenderOptions {
        compare && lap >= 1 ? base.union(.disableMotionBlur) : base.union(unneeded)
    }
}
