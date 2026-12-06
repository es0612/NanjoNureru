import Foundation

/// 自己ベスト（塗った m²）と遊んだ回数を UserDefaults に保存する。
public final class BestScoreStore {
    private enum Key {
        static let best = "bestArea"
        static let playCount = "playCount"
    }

    private let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    public var best: Float { defaults.float(forKey: Key.best) }

    public var playCount: Int { defaults.integer(forKey: Key.playCount) }

    /// 1 ラウンドの結果を記録する。自己ベストを厳密に上回ったら更新して true を返す。
    @discardableResult
    public func record(_ area: Float) -> Bool {
        defaults.set(playCount + 1, forKey: Key.playCount)
        guard area > best else { return false }
        defaults.set(area, forKey: Key.best)
        return true
    }
}
