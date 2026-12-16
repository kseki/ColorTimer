import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let engine = TimerEngine()
    private var ticker: TimerTicker?
    private var statusItemController: StatusItemController?
    private var wakeObserver: NSObjectProtocol?

    func applicationDidFinishLaunching(_: Notification) {
        let ticker = TimerTicker(engine: engine)
        self.ticker = ticker
        statusItemController = StatusItemController(engine: engine, ticker: ticker)
        observeWake()
        Log.app.info("ColorTimer 起動")
        startFromLaunchArgumentIfNeeded()
    }

    /// Debug ビルドでは `-debugStartSeconds 10` を付けて起動すると、すぐにカウントダウンを始める（動作確認用）。
    private func startFromLaunchArgumentIfNeeded() {
        #if DEBUG
            let seconds = UserDefaults.standard.double(forKey: "debugStartSeconds")
            guard seconds > 0 else { return }
            engine.start(duration: seconds)
            ticker?.stateDidChange()
        #endif
    }

    /// スリープ中に終了時刻を過ぎていたら、復帰時に終了処理をする。
    private func observeWake() {
        wakeObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                Log.timer.info("スリープから復帰")
                self?.ticker?.refresh()
            }
        }
    }
}
