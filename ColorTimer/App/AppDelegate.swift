import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let engine = TimerEngine()
    private var ticker: TimerTicker?
    private var timerController: TimerController?
    private var statusItemController: StatusItemController?
    private let indicatorModel = IndicatorModel()
    private var indicatorPanels: IndicatorPanelController?
    private var wakeObserver: NSObjectProtocol?
    private var defaultsObserver: NSObjectProtocol?
    private let settingsWindow = SettingsWindowController()
    private let loginItem = LoginItemController()

    func applicationDidFinishLaunching(_: Notification) {
        let ticker = TimerTicker(engine: engine)
        self.ticker = ticker
        let timerController = TimerController(engine: engine, ticker: ticker)
        self.timerController = timerController
        let popover = PopoverController(timer: timerController, model: indicatorModel)
        let statusItemController = StatusItemController(
            timer: timerController,
            popover: popover,
            settingsWindow: settingsWindow
        )
        self.statusItemController = statusItemController
        let indicatorPanels = IndicatorPanelController(model: indicatorModel)
        self.indicatorPanels = indicatorPanels
        ticker.isIndicatorVisible = indicatorPanels.isAnyIndicatorEnabled
        ticker.onRefresh = { [weak self] in
            guard let self else { return }
            statusItemController.updateButton()
            indicatorModel.update(from: engine)
            indicatorPanels.refresh()
        }
        ticker.onFinish = { Self.playEndSoundIfNeeded() }
        loginItem.loadFromSystem()
        observeWake()
        observeSettings()
        Log.app.info("ColorTimer 起動")
        startFromLaunchArgumentIfNeeded()
    }

    /// Debug ビルドでは `-debugStartSeconds 10` を付けて起動すると、すぐにカウントダウンを始める（動作確認用）。
    private func startFromLaunchArgumentIfNeeded() {
        #if DEBUG
            let seconds = UserDefaults.standard.double(forKey: "debugStartSeconds")
            guard seconds > 0 else { return }
            timerController?.start(seconds: seconds)
        #endif
    }

    /// 終了音（SPEC 4.4）。システムサウンドの「Glass」を鳴らす。
    private static func playEndSoundIfNeeded() {
        let enabled =
            UserDefaults.standard.object(forKey: SettingsKey.playEndSound) as? Bool ?? SettingsDefault.playEndSound
        guard enabled else { return }
        NSSound(named: NSSound.Name("Glass"))?.play()
    }

    /// 設定が変わったら、表示・非表示や位置、更新頻度をすぐに反映する。
    private func observeSettings() {
        defaultsObserver = NotificationCenter.default.addObserver(
            forName: UserDefaults.didChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, let indicatorPanels = self.indicatorPanels, let ticker = self.ticker else { return }
                self.loginItem.settingsDidChange()
                self.statusItemController?.updateButton()
                indicatorPanels.refresh()
                let visible = indicatorPanels.isAnyIndicatorEnabled
                if ticker.isIndicatorVisible != visible { ticker.isIndicatorVisible = visible }
            }
        }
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
