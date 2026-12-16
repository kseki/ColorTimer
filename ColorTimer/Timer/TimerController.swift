import Foundation

/// UI からタイマーを操作する窓口。TimerEngine の操作と TimerTicker への通知をまとめる。
@MainActor
final class TimerController {
    let engine: TimerEngine
    let ticker: TimerTicker

    init(engine: TimerEngine, ticker: TimerTicker) {
        self.engine = engine
        self.ticker = ticker
    }

    func start(seconds: TimeInterval) {
        engine.start(duration: seconds)
        ticker.stateDidChange()
    }

    func start(minutes: Int) {
        start(seconds: TimeInterval(minutes * 60))
    }

    func togglePause() {
        engine.togglePause()
        ticker.stateDidChange()
    }

    func stop() {
        engine.stop()
        ticker.stateDidChange()
    }
}
