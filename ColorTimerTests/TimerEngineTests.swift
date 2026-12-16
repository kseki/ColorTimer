import Foundation
import Testing

@testable import ColorTimer

@MainActor
@Suite("TimerEngine")
struct TimerEngineTests {
    let clock = FixedClock()

    func makeEngine() -> TimerEngine {
        TimerEngine(now: clock.now)
    }

    @Test("初期状態は idle で残り 0")
    func initialState() {
        let engine = makeEngine()
        #expect(engine.state == .idle)
        #expect(engine.remaining == 0)
        #expect(engine.fractionRemaining == 0)
    }

    @Test("スタート直後は残りが設定時間と同じ")
    func startSetsRemaining() {
        let engine = makeEngine()
        engine.start(duration: 600)
        #expect(engine.state == .running)
        #expect(engine.remaining == 600)
        #expect(engine.fractionRemaining == 1)
    }

    @Test("0 以下の時間ではスタートしない", arguments: [0.0, -1.0])
    func startIgnoresNonPositive(duration: TimeInterval) {
        let engine = makeEngine()
        engine.start(duration: duration)
        #expect(engine.state == .idle)
    }

    @Test("時間が進むと残りが減る")
    func remainingDecreases() {
        let engine = makeEngine()
        engine.start(duration: 600)
        clock.advance(by: 150)
        #expect(engine.remaining == 450)
        #expect(engine.fractionRemaining == 0.75)
    }

    @Test("残りは終了時刻から計算され、update を呼ばなくても正しい")
    func remainingIsComputedFromEndDate() {
        let engine = makeEngine()
        engine.start(duration: 60)
        clock.advance(by: 59.5)
        #expect(engine.remaining == 0.5)
    }

    @Test("終了時刻を過ぎると update で finished になり、onFinish が一度だけ呼ばれる")
    func finishes() {
        let engine = makeEngine()
        var finishCount = 0
        engine.onFinish = { finishCount += 1 }
        engine.start(duration: 10)

        clock.advance(by: 9.9)
        #expect(engine.update() == false)
        #expect(engine.state == .running)

        clock.advance(by: 0.1)
        #expect(engine.update() == true)
        #expect(engine.state == .finished)
        #expect(engine.remaining == 0)

        #expect(engine.update() == false)
        #expect(finishCount == 1)
    }

    @Test("スリープ中に終了時刻を大きく過ぎても、復帰時の update で終了する")
    func finishesAfterLongSleep() {
        let engine = makeEngine()
        engine.start(duration: 60)
        clock.advance(by: 3600)
        #expect(engine.remaining == 0)
        #expect(engine.update() == true)
        #expect(engine.state == .finished)
    }

    @Test("一時停止中は時間が進んでも残りが変わらない")
    func pauseFreezesRemaining() {
        let engine = makeEngine()
        engine.start(duration: 600)
        clock.advance(by: 100)
        engine.pause()
        #expect(engine.state == .paused)

        clock.advance(by: 1000)
        #expect(engine.remaining == 500)
        #expect(engine.update() == false)
        #expect(engine.state == .paused)
    }

    @Test("再開すると一時停止した時点から続きを数える")
    func resumeContinues() {
        let engine = makeEngine()
        engine.start(duration: 600)
        clock.advance(by: 100)
        engine.pause()
        clock.advance(by: 1000)
        engine.resume()
        #expect(engine.state == .running)
        #expect(engine.remaining == 500)

        clock.advance(by: 200)
        #expect(engine.remaining == 300)
    }

    @Test("togglePause で一時停止と再開が切り替わる")
    func togglePause() {
        let engine = makeEngine()
        engine.togglePause()
        #expect(engine.state == .idle)

        engine.start(duration: 60)
        engine.togglePause()
        #expect(engine.state == .paused)
        engine.togglePause()
        #expect(engine.state == .running)
    }

    @Test("running 以外での pause、paused 以外での resume は何もしない")
    func invalidTransitionsAreIgnored() {
        let engine = makeEngine()
        engine.pause()
        #expect(engine.state == .idle)
        engine.resume()
        #expect(engine.state == .idle)

        engine.start(duration: 60)
        engine.resume()
        #expect(engine.state == .running)
        #expect(engine.remaining == 60)
    }

    @Test("停止すると idle に戻る", arguments: [false, true])
    func stopReturnsToIdle(pausedFirst: Bool) {
        let engine = makeEngine()
        engine.start(duration: 60)
        if pausedFirst { engine.pause() }
        engine.stop()
        #expect(engine.state == .idle)
        #expect(engine.remaining == 0)
        #expect(engine.duration == 0)
    }

    @Test("実行中にスタートし直すと新しい時間で始まる")
    func restartWhileRunning() {
        let engine = makeEngine()
        engine.start(duration: 600)
        clock.advance(by: 300)
        engine.start(duration: 120)
        #expect(engine.state == .running)
        #expect(engine.duration == 120)
        #expect(engine.remaining == 120)
    }

    @Test("一時停止中にスタートし直すと running になる")
    func restartWhilePaused() {
        let engine = makeEngine()
        engine.start(duration: 600)
        engine.pause()
        engine.start(duration: 60)
        #expect(engine.state == .running)
        #expect(engine.remaining == 60)
    }

    @Test("acknowledgeFinish は finished のときだけ idle に戻す")
    func acknowledgeFinish() {
        let engine = makeEngine()
        engine.start(duration: 10)
        engine.acknowledgeFinish()
        #expect(engine.state == .running)

        clock.advance(by: 10)
        engine.update()
        engine.acknowledgeFinish()
        #expect(engine.state == .idle)
    }

    @Test("running 中の表示更新は、見えていれば 10Hz、何も見えていなければ 1Hz")
    func refreshIntervalWhileRunning() {
        #expect(TimerEngine.refreshInterval(state: .running, isIndicatorVisible: true) == 0.1)
        #expect(TimerEngine.refreshInterval(state: .running, isIndicatorVisible: false) == 1.0)
    }

    @Test("終了直後はフラッシュのために 10Hz で更新する")
    func refreshIntervalWhileFinished() {
        #expect(TimerEngine.refreshInterval(state: .finished, isIndicatorVisible: false) == 0.1)
    }

    @Test("終了からの経過時間は finished のときだけ得られる")
    func timeSinceFinish() {
        let engine = makeEngine()
        engine.start(duration: 10)
        #expect(engine.timeSinceFinish == nil)
        clock.advance(by: 12)
        engine.update()
        #expect(engine.timeSinceFinish == 0)
        clock.advance(by: 0.6)
        #expect(abs((engine.timeSinceFinish ?? 0) - 0.6) < 1e-9)
        engine.acknowledgeFinish()
        #expect(engine.timeSinceFinish == nil)
    }

    @Test("idle と paused は表示更新しない", arguments: [TimerState.idle, .paused])
    func noRefreshUnlessRunning(state: TimerState) {
        #expect(TimerEngine.refreshInterval(state: state, isIndicatorVisible: true) == nil)
    }
}
