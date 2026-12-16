import Foundation
import Testing

@testable import ColorTimer

@Suite("SegmentLayout")
struct SegmentLayoutTests {
    let layout = SegmentLayout(colorSteps: 10, redZoneRatio: 0.10)

    @Test("既定ではセグメント 60、赤ゾーン 6")
    func defaults() {
        #expect(layout.count == 60)
        #expect(layout.colorIndices.count == 60)
        #expect(layout.redZoneCount == 6)
    }

    @Test("赤ゾーン（インデックス 0 側）はすべて最後の色")
    func redZoneIsLastColor() {
        #expect(layout.colorIndices.prefix(6).allSatisfy { $0 == 9 })
        #expect(layout.colorIndices[6] != 9)
    }

    @Test("残りの 54 個には、赤の手前の色から緑まで 9 色が 6 個ずつ並ぶ")
    func otherColorsAreEven() {
        let others = Array(layout.colorIndices.dropFirst(6))
        #expect(others.first == 8)
        #expect(others.last == 0)
        for color in 0...8 {
            #expect(others.filter { $0 == color }.count == 6)
        }
    }

    @Test("色のインデックスは緑側に向かって増えない（単調）")
    func monotonic() {
        for (previous, next) in zip(layout.colorIndices, layout.colorIndices.dropFirst()) {
            #expect(next <= previous)
        }
    }

    @Test("割り切れない設定でも、すべての色が使われ範囲内に収まる", arguments: [4, 7, 12], [0.05, 0.13, 0.25])
    func unevenSettings(steps: Int, ratio: Double) {
        let layout = SegmentLayout(colorSteps: steps, redZoneRatio: ratio)
        #expect(Set(layout.colorIndices) == Set(0..<steps))
        #expect(layout.colorIndices.allSatisfy { (0..<steps).contains($0) })
        #expect(layout.colorIndices.filter { $0 == steps - 1 }.count == layout.redZoneCount)
    }

    @Test(
        "点灯数は残りの割合に比例し、0 より大きければ最低 1",
        arguments: [
            (1.0, 60),
            (0.75, 45),
            (0.5, 30),
            (0.1, 6),
            (0.0001, 1),
            (0.0, 0),
            (1.5, 60),
            (-0.1, 0),
        ]
    )
    func litCount(fraction: Double, expected: Int) {
        #expect(layout.litCount(fractionRemaining: fraction) == expected)
    }

    @Test("赤ゾーンの判定")
    func redZone() {
        #expect(!layout.isInRedZone(litCount: 0))
        #expect(layout.isInRedZone(litCount: 1))
        #expect(layout.isInRedZone(litCount: 6))
        #expect(!layout.isInRedZone(litCount: 7))
    }
}
