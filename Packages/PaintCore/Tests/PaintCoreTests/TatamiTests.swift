import Testing
@testable import PaintCore

struct TatamiTests {
    @Test func oneTatamiOfAreaIsOne() {
        #expect(Tatami.count(squareMeters: 1.62) == 1.0)
    }

    @Test func zeroAreaIsZero() {
        #expect(Tatami.count(squareMeters: 0) == 0)
    }

    @Test func negativeAndNonFiniteAreZero() {
        #expect(Tatami.count(squareMeters: -3) == 0)
        #expect(Tatami.count(squareMeters: .nan) == 0)
        #expect(Tatami.count(squareMeters: .infinity) == 0)
    }

    /// 実機に近い値（12-06 の記録 5.32 m²）は約 3.3 畳。
    @Test func realisticAreaConverts() {
        let count = Tatami.count(squareMeters: 5.32)
        #expect(abs(count - 3.284) < 0.01)
    }

    /// 画面に出す文字（小数 1 桁）。
    @Test func textRoundsToOneDecimal() {
        #expect(Tatami.text(squareMeters: 5.32) == "約 3.3 畳ぶん")
        #expect(Tatami.text(squareMeters: 0) == "約 0.0 畳ぶん")
        #expect(Tatami.text(squareMeters: .nan) == "約 0.0 畳ぶん")
    }

    /// 数だけの文字は、「約 3.3 畳ぶん」の数と同じ。
    @Test func numberMatchesText() {
        #expect(Tatami.number(squareMeters: 5.32) == "3.3")
        #expect(Tatami.number(squareMeters: 0) == "0.0")
        #expect(Tatami.number(squareMeters: .nan) == "0.0")
    }
}
