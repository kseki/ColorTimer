import Foundation
import Observation

/// インジケーターの View が描画に使う値。TimerTicker の更新のたびに TimerEngine から写す。
@MainActor
@Observable
final class IndicatorModel {
    private(set) var state: TimerState = .idle
    private(set) var remaining: TimeInterval = 0
    private(set) var fractionRemaining: Double = 0
    /// 赤ゾーンの点滅の「暗い側」の時間帯か。点滅するかどうかは View が赤ゾーンと設定から決める。
    private(set) var isBlinkDimPhase = false
    /// 終了時のフラッシュが点灯しているか。
    private(set) var isFlashOn = false

    func update(from engine: TimerEngine) {
        assign(\.state, engine.state)
        assign(\.remaining, engine.remaining)
        assign(\.fractionRemaining, engine.fractionRemaining)
        assign(
            \.isBlinkDimPhase, engine.state == .running && IndicatorEffects.isBlinkDimPhase(remaining: engine.remaining)
        )
        assign(\.isFlashOn, engine.timeSinceFinish.map(IndicatorEffects.isFlashOn(timeSinceFinish:)) ?? false)
    }

    /// 値が変わったときだけ書き込み、無駄な再描画を避ける。
    private func assign<Value: Equatable>(_ keyPath: ReferenceWritableKeyPath<IndicatorModel, Value>, _ value: Value) {
        if self[keyPath: keyPath] != value { self[keyPath: keyPath] = value }
    }
}
