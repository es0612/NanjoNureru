import Testing
@testable import PaintCore

struct RoundTests {
    @Test func startsScanningWithFullTime() {
        let r = Round()
        #expect(r.phase == .scanning)
        #expect(r.remaining == 60)
    }

    @Test func startIsIgnoredWhileScanning() {
        var r = Round()
        r.start()
        #expect(r.phase == .scanning)
    }

    @Test func runsToFinishInSmallSteps() {
        var r = Round()
        r.surfaceFound()
        r.start()
        for _ in 0 ..< (60 * 60) { r.advance(by: 1.0 / 60) }
        #expect(r.phase == .finished)
        #expect(r.remaining == 0)
    }

    @Test func largeStepClampsToZeroAndFinishes() {
        var r = Round()
        r.surfaceFound()
        r.start()
        r.advance(by: 75)
        #expect(r.remaining == 0)
        #expect(r.phase == .finished)
    }

    @Test func pauseStopsClockAndResumeContinuesToFinish() {
        var r = Round()
        r.surfaceFound()
        r.start()
        r.advance(by: 10)
        r.pause()
        r.advance(by: 30)
        #expect(r.remaining == 50)
        #expect(r.phase == .paused)
        r.resume()
        r.advance(by: 49.5)
        #expect(r.phase == .playing)
        r.advance(by: 0.5)
        #expect(r.phase == .finished)
        #expect(r.remaining == 0)
    }

    @Test func surfacesLostWhilePausedReturnsToScanningKeepingRemaining() {
        var r = Round()
        r.surfaceFound()
        r.start()
        r.advance(by: 10)
        r.pause()
        r.surfacesLost()
        #expect(r.phase == .scanning)
        #expect(r.remaining == 50)
        r.surfaceFound()
        r.start()
        #expect(r.phase == .playing)
        r.advance(by: 50)
        #expect(r.phase == .finished)
    }

    @Test func acceptsHitsOnlyWhilePlaying() {
        var r = Round()
        #expect(!r.acceptsHits)
        r.surfaceFound()
        #expect(!r.acceptsHits)
        r.start()
        #expect(r.acceptsHits)
        r.pause()
        #expect(!r.acceptsHits)
        r.resume()
        r.advance(by: 60)
        #expect(!r.acceptsHits)
    }

    @Test func restartGivesASecondFullRoundToFinish() {
        var r = Round()
        r.surfaceFound()
        r.start()
        r.advance(by: 60)
        r.restart()
        #expect(r.phase == .ready)
        #expect(r.remaining == 60)
        r.start()
        r.advance(by: 60)
        #expect(r.phase == .finished)
    }
}
