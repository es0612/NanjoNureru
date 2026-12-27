#if DEBUG
import Foundation

/// 計測用: まわりの光の画像（AREnvironmentProbeAnchor）を増やさない方法の候補。
///
/// `environmentTexturing` は既定で none なのに、実機では歩くほど増えた（2026-12-27）。
/// AR の画面（ARView）の側が作らせていると見て、止め方を実機で比べる。
/// 起動の合図 `light=remove` のように選ぶ。選んだものは覚えておき、ホーム画面から開いても同じ方法で動く。
enum LightProbeFix: String, CaseIterable {
    /// 設定に none と書くだけ。
    case asIs
    /// 決まった光を渡し、まわりの光を要らなくする。
    case fixed
    /// 置かれるたびに取り除く。
    case remove
    /// AR が始まった後に none の設定で動かし直す。
    case rerun

    static let storeKey = "debug.lightProbeFix"
    static let prefix = "light="

    static func current(
        arguments: [String] = ProcessInfo.processInfo.arguments, defaults: UserDefaults = .standard
    ) -> LightProbeFix {
        if let name = arguments.first(where: { $0.hasPrefix(prefix) })?.dropFirst(prefix.count),
           let picked = LightProbeFix(rawValue: String(name)) {
            defaults.set(picked.rawValue, forKey: storeKey)
            return picked
        }
        return defaults.string(forKey: storeKey).flatMap(LightProbeFix.init) ?? .asIs
    }
}
#endif
