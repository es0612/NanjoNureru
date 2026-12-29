import Testing
@testable import PaintCore

struct TatamiMatsTests {
    /// 3.3 畳なら、3 枚が全部塗れて、4 枚目が 3 割。
    @Test func fullMatsThenOnePartialMat() {
        let fills = TatamiMats.fills(squareMeters: Tatami.squareMeters * 3.3)
        #expect(fills.count == 4)
        #expect(fills[0] == 1 && fills[1] == 1 && fills[2] == 1)
        #expect(abs(fills[3] - 0.3) < 0.001)
    }

    /// 0 畳や少しだけのときも 4 枚を並べる（あとどれだけ塗れるかが見えるように）。
    @Test func atLeastFourMats() {
        #expect(TatamiMats.fills(squareMeters: 0) == [0, 0, 0, 0])
        #expect(TatamiMats.fills(squareMeters: .nan) == [0, 0, 0, 0])
        #expect(TatamiMats.fills(squareMeters: Tatami.squareMeters * 4) == [1, 1, 1, 1])
    }

    @Test func growsWithAreaUpToTwelveMats() {
        let seven = TatamiMats.fills(squareMeters: Tatami.squareMeters * 6.5)
        #expect(seven.count == 7)
        #expect(abs((seven.last ?? 0) - 0.5) < 0.001)
        #expect(TatamiMats.fills(squareMeters: Tatami.squareMeters * 40) == Array(repeating: 1, count: 12))
    }

    /// 1 段は 6 枚まで。それより多いときは 2 段に分ける。
    @Test func rowsAreAtMostSix() {
        #expect(TatamiMats.rows(count: 4) == [0 ..< 4])
        #expect(TatamiMats.rows(count: 6) == [0 ..< 6])
        #expect(TatamiMats.rows(count: 7) == [0 ..< 4, 4 ..< 7])
        #expect(TatamiMats.rows(count: 12) == [0 ..< 6, 6 ..< 12])
        #expect(TatamiMats.rows(count: 0).isEmpty)
    }
}
