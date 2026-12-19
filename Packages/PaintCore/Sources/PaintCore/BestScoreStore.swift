import Foundation

/// 自己ベスト（塗った m²）・遊んだ回数・遊んだ回の記録（最大 50 回）を UserDefaults に保存する。
public final class BestScoreStore {
    private enum Key {
        static let best = "bestArea"
        static let playCount = "playCount"
        static let history = "playHistory"
    }

    private let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    public var best: Float { defaults.float(forKey: Key.best) }

    public var playCount: Int { defaults.integer(forKey: Key.playCount) }

    /// 遊んだ回の記録。読めない（型が違う・壊れている）ときは 0 件、壊れた 1 件はその 1 件だけを飛ばす。
    public var history: PlayHistory {
        guard let data = defaults.data(forKey: Key.history),
              let items = try? JSONDecoder().decode([Lossy].self, from: data)
        else { return PlayHistory() }
        return PlayHistory(records: items.compactMap(\.record))
    }

    /// 記録を丸ごと置き換える（Simulator の確認用。Debug の起動の合図から呼ぶ）。
    /// 画面の確認で食い違わないよう、自己ベストも記録の 1 位（0 件なら 0）に揃える。
    public func replaceHistory(_ history: PlayHistory) {
        save(history)
        defaults.set(history.ranking.first?.area ?? 0, forKey: Key.best)
    }

    /// 1 ラウンドの結果を記録する。自己ベストを厳密に上回ったら更新して true を返す。
    @discardableResult
    public func record(_ area: Float, at date: Date = Date()) -> Bool {
        defaults.set(playCount + 1, forKey: Key.playCount)
        var h = history
        h.append(PlayRecord(date: date, area: area))
        save(h)
        guard area > best else { return false }
        defaults.set(area, forKey: Key.best)
        return true
    }

    private func save(_ history: PlayHistory) {
        // 面積は PlayRecord が有限の値にしているので、書き出しで失敗しない。
        guard let data = try? JSONEncoder().encode(history.records) else { return }
        defaults.set(data, forKey: Key.history)
    }

    /// 1 件ずつ読み、壊れた件だけを nil にする。
    private struct Lossy: Decodable {
        let record: PlayRecord?
        init(from decoder: Decoder) throws {
            record = try? PlayRecord(from: decoder)
        }
    }
}
