import Testing
@testable import PaintCore

struct DrawProbeTests {
    @Test func fitsInOneRound() {
        #expect(Double(DrawProbe.stages.count) * DrawProbe.stageSeconds == Round.duration)
    }

    @Test func everyKindRunsAndIsSeparatedByNone() {
        #expect(Set(DrawProbe.stages) == Set(DrawProbe.Kind.allCases))
        for (index, kind) in DrawProbe.stages.enumerated() {
            #expect((kind == .none) == (index % 2 == 0), "\(index): \(kind)")
        }
        #expect(DrawProbe.stages[1] == .play)
        #expect(DrawProbe.stages.last == .play)
    }

    @Test func stageFollowsTheClockAndStaysOnTheLast() {
        #expect(DrawProbe.stageIndex(at: -1) == 0)
        #expect(DrawProbe.stageIndex(at: 4.99) == 0)
        #expect(DrawProbe.stageIndex(at: 5) == 1)
        #expect(DrawProbe.stageIndex(at: 59.9) == 11)
        #expect(DrawProbe.stageIndex(at: 60) == 11)
        #expect(DrawProbe.stageIndex(at: 75) == 11)
    }
}
