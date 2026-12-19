import Foundation
import Testing
@testable import PaintCore

struct PlayHistoryTests {
    private let t0 = Date(timeIntervalSince1970: 1_800_000_000)

    private func rec(_ area: Float, minutes: Double = 0) -> PlayRecord {
        PlayRecord(date: t0.addingTimeInterval(minutes * 60), area: area)
    }

    @Test func recentIsNewestFirstAndRankingIsLargestFirst() {
        var h = PlayHistory()
        h.append(rec(1, minutes: 0))
        h.append(rec(3, minutes: 1))
        h.append(rec(2, minutes: 2))
        #expect(h.recent.map(\.area) == [2, 3, 1])
        #expect(h.ranking.map(\.area) == [3, 2, 1])
        #expect(h.rankOfLatest == 2)
    }

    @Test func sameAreaRanksTheEarlierPlayHigher() {
        var h = PlayHistory()
        h.append(rec(2, minutes: 0))
        h.append(rec(2, minutes: 5))
        #expect(h.ranking.map(\.date) == [t0, t0.addingTimeInterval(300)])
        #expect(h.rankOfLatest == 2)
    }

    @Test func clockSetBackwardsKeepsPlayOrder() {
        var h = PlayHistory()
        h.append(rec(1, minutes: 60))
        h.append(rec(2, minutes: 0)) // 時計が 1 時間戻った
        #expect(h.recent.map(\.area) == [2, 1])
        h.append(rec(2, minutes: -30))
        // 同じ面積は、日時ではなく遊んだ順の早い方が上
        #expect(h.ranking.map(\.date) == [t0, t0.addingTimeInterval(-1800), t0.addingTimeInterval(3600)])
    }

    @Test func emptyHistoryHasNoRank() {
        let h = PlayHistory()
        #expect(h.recent.isEmpty)
        #expect(h.ranking.isEmpty)
        #expect(h.rankOfLatest == nil)
    }

    @Test func rankBelowTenIsNil() {
        var h = PlayHistory()
        for i in 0 ..< 10 { h.append(rec(Float(10 + i), minutes: Double(i))) }
        h.append(rec(1, minutes: 20))
        #expect(h.rankOfLatest == nil)
        h.append(rec(100, minutes: 21))
        #expect(h.rankOfLatest == 1)
        #expect(h.ranking.count == PlayHistory.rankingSize)
    }

    @Test func capacityDropsOldestOutsideTopTenAndKeepsBest() {
        var h = PlayHistory()
        // 最初の回が自己ベスト。そのあと小さい回を 51 回
        h.append(rec(9, minutes: 0))
        for i in 1 ... 49 { h.append(rec(0.5, minutes: Double(i))) }
        #expect(h.records.count == 50)
        h.append(rec(0.1, minutes: 50)) // 51 回目
        #expect(h.records.count == 50)
        #expect(h.records.first?.area == 9, "自己ベストの回が消えた")
        h.append(rec(0.2, minutes: 51)) // 52 回目（2 周目）
        #expect(h.records.count == 50)
        #expect(h.ranking.first?.area == 9)
        #expect(h.recent.first?.area == 0.2)
        // 消えたのは、上位 10（9 と、古い方の 0.5 が 9 件）に入らない回のうち古い 2 件（minutes 10 と 11）
        #expect(h.records.filter { $0.area == 0.5 }.count == 47)
    }

    @Test func capacityNeverDropsAnyTopTen() {
        var h = PlayHistory()
        for i in 0 ..< 10 { h.append(rec(Float(100 + i), minutes: Double(i))) }
        for i in 10 ..< 80 { h.append(rec(1, minutes: Double(i))) }
        #expect(h.records.count == 50)
        #expect(h.ranking.map(\.area) == (100 ..< 110).reversed().map(Float.init))
        #expect(h.recent.first?.date == t0.addingTimeInterval(79 * 60))
    }

    @Test func nonFiniteOrNegativeAreaBecomesZero() {
        var h = PlayHistory()
        h.append(rec(.nan))
        h.append(rec(-.infinity))
        h.append(rec(-1))
        h.append(rec(.infinity))
        #expect(h.records.map(\.area) == [0, 0, 0, 0])
        #expect(h.ranking.count == 4)
    }

    @Test func initTrimsAnOversizedList() {
        let many = (0 ..< 70).map { rec(Float($0), minutes: Double($0)) }
        let h = PlayHistory(records: many)
        #expect(h.records.count == 50)
        #expect(h.ranking.first?.area == 69)
        #expect(h.recent.first?.area == 69)
    }

    @Test func tatamiComesFromArea() {
        #expect(rec(1.62).tatami == 1)
        #expect(rec(0).tatami == 0)
    }
}
