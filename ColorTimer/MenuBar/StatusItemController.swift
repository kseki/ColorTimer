import AppKit

/// メニューバーのアイコン。
///
/// Phase 1 では、動作確認用の仮メニュー（プリセットで開始・一時停止・停止・終了）を出す。
/// Phase 3 で左クリックの設定パネル、Phase 4 で右クリックの表示オプションに置き換える。
@MainActor
final class StatusItemController: NSObject, NSMenuDelegate {
    private let engine: TimerEngine
    private let ticker: TimerTicker
    private let statusItem: NSStatusItem

    init(engine: TimerEngine, ticker: TimerTicker) {
        self.engine = engine
        self.ticker = ticker
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        super.init()

        let image = NSImage(systemSymbolName: "timer", accessibilityDescription: "ColorTimer")
        image?.isTemplate = true
        statusItem.button?.image = image
        statusItem.button?.imagePosition = .imageLeading

        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu

        ticker.onRefresh = { [weak self] in self?.updateButton() }
        updateButton()
    }

    // MARK: - NSMenuDelegate

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()

        let debugItem = NSMenuItem(title: "10秒（動作確認用）", action: #selector(startSeconds(_:)), keyEquivalent: "")
        debugItem.target = self
        debugItem.tag = 10
        menu.addItem(debugItem)

        for minutes in SettingsDefault.presetMinutes {
            let item = NSMenuItem(title: "\(minutes)分", action: #selector(startSeconds(_:)), keyEquivalent: "")
            item.target = self
            item.tag = minutes * 60
            menu.addItem(item)
        }

        if engine.state == .running || engine.state == .paused {
            menu.addItem(.separator())
            let pauseTitle = engine.state == .running ? "一時停止" : "再開"
            let pauseItem = NSMenuItem(title: pauseTitle, action: #selector(togglePause), keyEquivalent: "")
            pauseItem.target = self
            menu.addItem(pauseItem)
            let stopItem = NSMenuItem(title: "停止", action: #selector(stop), keyEquivalent: "")
            stopItem.target = self
            menu.addItem(stopItem)
        }

        menu.addItem(.separator())
        let quitItem = NSMenuItem(title: "終了", action: #selector(quit), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)
    }

    // MARK: - Actions

    @objc private func startSeconds(_ sender: NSMenuItem) {
        engine.start(duration: TimeInterval(sender.tag))
        ticker.stateDidChange()
    }

    @objc private func togglePause() {
        engine.togglePause()
        ticker.stateDidChange()
    }

    @objc private func stop() {
        engine.stop()
        ticker.stateDidChange()
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }

    /// 動作確認用に、実行中は残り時間をアイコンの横に出す。Phase 6 でミニゲージに置き換える。
    private func updateButton() {
        switch engine.state {
        case .running:
            statusItem.button?.title = " " + TimeText.format(engine.remaining)
        case .paused:
            statusItem.button?.title = " " + TimeText.format(engine.remaining) + " ⏸"
        case .finished:
            statusItem.button?.title = " 0"
        case .idle:
            statusItem.button?.title = ""
        }
    }
}
