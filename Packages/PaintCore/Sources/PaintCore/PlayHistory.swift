import Foundation

/// 遊んだ 1 回の記録。畳の数は面積から出す（保存しない）。
public struct PlayRecord: Codable, Equatable, Sendable {
    /// 遊び終わった日時。表示にだけ使う（並べ替えには使わない）。
    public let date: Date
    /// 塗った面積（m²）。非数・負の値は 0 にする。
    public let area: Float

    public init(date: Date, area: Float) {
        self.date = date
        self.area = area.isFinite && area > 0 ? area : 0
    }

    public var tatami: Float { Tatami.count(squareMeters: area) }
}

/// 端末の中の記録一覧。遊んだ順（古い方から）に持ち、上位と最近の 2 つの見方を返す。
///
/// 並べ替えは「面積の大きい順、同じなら先に遊んだ回が上」。日時ではなく遊んだ順で比べるので、
/// 時計を戻されても崩れない。上限を超えたら、上位 10 件に入らない回のうち、いちばん古い回を消す。
public struct PlayHistory: Equatable, Sendable {
    /// 残す回の上限（1 件 50 バイト前後で、50 件でも約 2.5KB）。
    public static let capacity = 50
    /// ランキングに出す数。この件数は上限を超えても消さない。
    public static let rankingSize = 10

    /// 遊んだ順（古い方から）。
    public private(set) var records: [PlayRecord]

    public init(records: [PlayRecord] = []) {
        self.records = records.map { PlayRecord(date: $0.date, area: $0.area) }
        trim()
    }

    public mutating func append(_ record: PlayRecord) {
        records.append(PlayRecord(date: record.date, area: record.area))
        trim()
    }

    /// 新しい順。
    public var recent: [PlayRecord] { records.reversed() }

    /// 面積の大きい順・上位 10 件。
    public var ranking: [PlayRecord] { rankedIndices.prefix(Self.rankingSize).map { records[$0] } }

    /// 最後に足した回の順位（1 から）。10 位より下、または 0 件なら nil。
    public var rankOfLatest: Int? {
        guard !records.isEmpty,
              let position = rankedIndices.prefix(Self.rankingSize).firstIndex(of: records.count - 1)
        else { return nil }
        return position + 1
    }

    /// 並べ替えた添え字（面積の大きい順、同じなら遊んだ順の早い方）。
    private var rankedIndices: [Int] {
        records.indices.sorted { a, b in
            records[a].area != records[b].area ? records[a].area > records[b].area : a < b
        }
    }

    private mutating func trim() {
        while records.count > Self.capacity {
            let top = Set(rankedIndices.prefix(Self.rankingSize))
            guard let oldest = records.indices.first(where: { !top.contains($0) }) else { return }
            records.remove(at: oldest)
        }
    }
}
