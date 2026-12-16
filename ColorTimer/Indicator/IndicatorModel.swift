import Foundation
import Observation

/// インジケーターの View が描画に使う値。TimerTicker の更新のたびに TimerEngine から写す。
@MainActor
@Observable
final class IndicatorModel {
    private(set) var state: TimerState = .idle
    private(set) var remaining: TimeInterval = 0
    private(set) var fractionRemaining: Double = 0

    func update(from engine: TimerEngine) {
        if state != engine.state { state = engine.state }
        let newRemaining = engine.remaining
        if remaining != newRemaining { remaining = newRemaining }
        let newFraction = engine.fractionRemaining
        if fractionRemaining != newFraction { fractionRemaining = newFraction }
    }
}
