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
