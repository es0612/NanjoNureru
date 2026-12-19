import Testing
@testable import PaintCore

struct SplatDensityTests {
    @Test func admitsUpToLimitInOneSpot() {
        var d = SplatDensity()
        let results = (0 ..< 6).map { i in d.admit(SIMD3<Float>(0.01 * Float(i % 3), 0, 0)) }
        #expect(results == [true, true, true, true, false, false])
    }

    @Test func separateSpotsAreIndependent() {
        var d = SplatDensity()
        for _ in 0 ..< SplatDensity.limit { d.admit([0, 0, 0]) }
        let samePlace = d.admit([0, 0, 0])
        let elsewhere = d.admit([0.5, 0, 0])
        #expect(!samePlace)
        #expect(elsewhere)
    }

    @Test func resetAllowsPlacingAgain() {
        var d = SplatDensity()
        for _ in 0 ..< SplatDensity.limit { d.admit([0, 0, 0]) }
        d.reset()
        let again = d.admit([0, 0, 0])
        #expect(again)
    }
}
