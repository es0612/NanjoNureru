import Foundation
import Testing
@testable import PaintCore

struct BestScoreStoreTests {
    private func makeDefaults() -> UserDefaults {
        let name = "test-\(UUID().uuidString)"
        let d = UserDefaults(suiteName: name)!
        d.removePersistentDomain(forName: name)
        return d
    }

    @Test func firstRecordBecomesBest() {
        let s = BestScoreStore(defaults: makeDefaults())
        #expect(s.record(1.5))
        #expect(s.best == 1.5)
        #expect(s.playCount == 1)
    }

    @Test func lowerOrEqualDoesNotReplaceBest() {
        let s = BestScoreStore(defaults: makeDefaults())
        s.record(2)
        #expect(!s.record(2))
        #expect(!s.record(1))
        #expect(s.best == 2)
        #expect(s.playCount == 3)
    }

    @Test func zeroAreaIsNotANewBest() {
        let s = BestScoreStore(defaults: makeDefaults())
        #expect(!s.record(0))
        #expect(s.best == 0)
    }

    @Test func survivesNewInstance() {
        let d = makeDefaults()
        BestScoreStore(defaults: d).record(3)
        #expect(BestScoreStore(defaults: d).best == 3)
        #expect(BestScoreStore(defaults: d).playCount == 1)
    }
}

struct BestScoreStoreHistoryTests {
    private func makeDefaults() -> UserDefaults {
        let name = "test-\(UUID().uuidString)"
        let d = UserDefaults(suiteName: name)!
        d.removePersistentDomain(forName: name)
        return d
    }

    private let t0 = Date(timeIntervalSince1970: 1_800_000_000)

    @Test func eachRecordIsKeptAndSurvivesNewInstance() {
        let d = makeDefaults()
        let s = BestScoreStore(defaults: d)
        s.record(1.5, at: t0)
        s.record(0, at: t0.addingTimeInterval(60))
        let again = BestScoreStore(defaults: d)
        #expect(again.history.recent.map(\.area) == [0, 1.5])
        #expect(again.history.recent.map(\.date) == [t0.addingTimeInterval(60), t0])
        #expect(again.playCount == 2)
    }

    @Test func rankingTopMatchesBestEvenPastCapacity() {
        let s = BestScoreStore(defaults: makeDefaults())
        s.record(4, at: t0)
        for i in 1 ... 51 { s.record(Float(i % 3), at: t0.addingTimeInterval(Double(i))) }
        #expect(s.history.records.count == PlayHistory.capacity)
        #expect(s.history.ranking.first?.area == s.best)
        #expect(s.best == 4)
        #expect(s.playCount == 52)
    }

    @Test func wrongTypeUnderKeyReadsAsEmptyAndNextSaveWorks() {
        let d = makeDefaults()
        d.set(42, forKey: "playHistory")
        d.set(Float(3), forKey: "bestArea")
        let s = BestScoreStore(defaults: d)
        #expect(s.history.records.isEmpty)
        #expect(s.best == 3)
        s.record(1, at: t0)
        #expect(s.history.records.map(\.area) == [1])
        #expect(s.best == 3)
    }

    @Test func brokenJSONReadsAsEmpty() {
        let d = makeDefaults()
        d.set(Data("{not json".utf8), forKey: "playHistory")
        let s = BestScoreStore(defaults: d)
        #expect(s.history.records.isEmpty)
        s.record(2, at: t0)
        #expect(BestScoreStore(defaults: d).history.records.count == 1)
    }

    @Test func oneBadEntrySkipsOnlyThatEntry() {
        let d = makeDefaults()
        let json = #"[{"date":0,"area":1.5},{"date":"x","area":2},{"area":3},{"date":10,"area":2.5}]"#
        d.set(Data(json.utf8), forKey: "playHistory")
        let s = BestScoreStore(defaults: d)
        #expect(s.history.records.map(\.area) == [1.5, 2.5])
    }

    @Test func oversizedStoredListIsTrimmedOnRead() {
        let d = makeDefaults()
        let s = BestScoreStore(defaults: d)
        s.replaceHistory(PlayHistory())
        let many = (0 ..< 60).map { PlayRecord(date: t0.addingTimeInterval(Double($0)), area: Float($0)) }
        d.set(try! JSONEncoder().encode(many), forKey: "playHistory")
        #expect(BestScoreStore(defaults: d).history.records.count == 50)
    }

    @Test func replaceHistoryAlignsBestWithTopRecord() {
        let s = BestScoreStore(defaults: makeDefaults())
        s.record(9, at: t0)
        s.replaceHistory(PlayHistory(records: [PlayRecord(date: t0, area: 2), PlayRecord(date: t0, area: 3)]))
        #expect(s.best == 3)
        s.replaceHistory(PlayHistory())
        #expect(s.best == 0)
        #expect(s.history.records.isEmpty)
    }
}
