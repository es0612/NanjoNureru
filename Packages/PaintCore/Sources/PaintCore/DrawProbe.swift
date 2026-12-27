import Foundation

/// 計測用の「描き方の比べ」の段取り（Debug の起動の合図 drawProbe が使う）。
///
/// 画像系のメモリは、一度大きくなると、しぶきを消せば下がり、置き直すと 1 秒で前の大きさに戻る（2026-12-27 の実機）。
/// そこで、1 周目はふつうに遊んで大きくし、2 周目に、1 周目のしぶきを同じ場所へ描き方だけ変えて出し直す。
/// 前の大きさに戻らない描き方があれば、それが直し方の候補になる。
/// 作りものの壁（WallProbe）と違い、本物の部屋に散らばったしぶきを、歩きながら見る。
public enum DrawProbe {
    public enum Kind: String, CaseIterable, Sendable {
        /// 何も出さない（下がった値の基準）。
        case none
        /// 今の描き方（半透明の合成。上がった値の基準）。
        case play
        /// 切り抜き（合成しない。透明か不透明かの 2 つだけ）。
        case cutout
        /// 今の描き方のまま、板を模様ごとに 1 つのメッシュにまとめる。
        case merged
        /// 今の描き方のまま、HDR を切る。
        case noHDR
        /// しぶきは出さず、飛ぶ弾だけを出す。
        case balls
    }

    /// 1 段の長さ（秒）。12 段で、1 周（60 秒）にちょうど収まる。
    public static let stageSeconds: Double = 5

    /// 比べる描き方の間に必ず「何も出さない」をはさみ、前の段の値を持ち越さないようにする。
    /// 今の描き方を最初と最後に置き、途中で様子が変わっていないかを見る。
    public static let stages: [Kind] = [
        .none, .play, .none, .cutout, .none, .merged, .none, .noHDR, .none, .balls, .none, .play,
    ]

    /// 周が始まってからの秒数で、今の段の番号を返す。最後の段は、周が終わるまで続ける。
    public static func stageIndex(at elapsed: Double) -> Int {
        min(Int((max(0, elapsed) / stageSeconds).rounded(.down)), stages.count - 1)
    }
}
