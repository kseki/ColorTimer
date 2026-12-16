import Foundation
import Testing

@testable import ColorTimer

@Suite("IndicatorEffects")
struct IndicatorEffectsTests {
    @Test("点滅は 0.8 秒周期で、半分ずつ明るい・暗いを繰り返す")
    func blinkPeriod() {
        #expect(IndicatorEffects.isBlinkDimPhase(remaining: 4.1))
        #expect(!IndicatorEffects.isBlinkDimPhase(remaining: 4.5))
        #expect(IndicatorEffects.isBlinkDimPhase(remaining: 4.9))
        #expect(!IndicatorEffects.isBlinkDimPhase(remaining: 5.3))
    }

    @Test("フラッシュは 0.25 秒ごとに点灯・消灯を 3 回繰り返す")
    func flashSequence() {
        let samples = stride(from: 0.1, to: 1.5, by: 0.25).map { IndicatorEffects.isFlashOn(timeSinceFinish: $0) }
        #expect(samples == [true, false, true, false, true, false])
    }

    @Test("フラッシュの点灯はちょうど 3 回")
    func flashCount() {
        var count = 0
        var previous = false
        for step in 0..<200 {
            let isOn = IndicatorEffects.isFlashOn(timeSinceFinish: Double(step) * 0.01)
            if isOn, !previous { count += 1 }
            previous = isOn
        }
        #expect(count == 3)
    }

    @Test("1.5 秒を過ぎたら、または負の時間なら消えたまま", arguments: [1.5, 2.0, 10.0, -0.1])
    func flashEnds(elapsed: TimeInterval) {
        #expect(!IndicatorEffects.isFlashOn(timeSinceFinish: elapsed))
    }
}

@Suite("IndicatorStyle.segmentOpacity")
struct SegmentOpacityTests {
    func opacity(isLit: Bool = true, showsDepleted: Bool = false, phase: IndicatorStyle.SegmentPhase) -> Double {
        IndicatorStyle.segmentOpacity(isLit: isLit, opacity: 0.8, showsDepleted: showsDepleted, phase: phase)
    }

    @Test("点灯中は設定の不透明度")
    func lit() {
        #expect(opacity(phase: .normal(dimmed: false)) == 0.8)
    }

    @Test("点滅の暗い側では暗くなる")
    func dimmed() {
        #expect(abs(opacity(phase: .normal(dimmed: true)) - 0.16) < 1e-9)
    }

    @Test("消えたセグメントは既定で非表示、枠を残す設定なら 15%")
    func depleted() {
        #expect(opacity(isLit: false, phase: .normal(dimmed: false)) == 0)
        #expect(opacity(isLit: false, showsDepleted: true, phase: .normal(dimmed: false)) == 0.15)
    }

    @Test("終了直後は消えたセグメントも含めて全体がフラッシュする")
    func finished() {
        #expect(opacity(isLit: false, phase: .finished(flashOn: true)) == 0.8)
        #expect(opacity(isLit: true, phase: .finished(flashOn: false)) == 0)
    }
}
