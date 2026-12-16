import AppKit

/// メニューバーのアイコン。左クリックで設定パネル、右クリックでメニューを出す。
///
/// 右クリックのメニューは動作確認用の仮のもの（一時停止・停止・終了）。Phase 4 で表示オプションに置き換える。
@MainActor
final class StatusItemController: NSObject, NSMenuDelegate {
    private let timer: TimerController
    private let popover: PopoverController
    private let statusItem: NSStatusItem
    private let menu = NSMenu()

    private var engine: TimerEngine { timer.engine }

    init(timer: TimerController, popover: PopoverController) {
        self.timer = timer
        self.popover = popover
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        super.init()

        let image = NSImage(systemSymbolName: "timer", accessibilityDescription: "ColorTimer")
        image?.isTemplate = true
        if let button = statusItem.button {
            button.image = image
            button.imagePosition = .imageLeading
            button.target = self
            button.action = #selector(buttonClicked(_:))
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }
        menu.delegate = self
        updateButton()
    }

    @objc private func buttonClicked(_ sender: NSStatusBarButton) {
        let event = NSApp.currentEvent
        let isRightClick = event?.type == .rightMouseUp || event?.modifierFlags.contains(.control) == true
        if isRightClick {
            popover.close()
            statusItem.menu = menu
            sender.performClick(nil)
            statusItem.menu = nil
        } else if popover.isShown {
            popover.close()
        } else {
            popover.show(relativeTo: sender)
        }
    }

    // MARK: - NSMenuDelegate

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()

        #if DEBUG
            let debugItem = NSMenuItem(title: "10秒（動作確認用）", action: #selector(startDebug), keyEquivalent: "")
            debugItem.target = self
            menu.addItem(debugItem)
            menu.addItem(.separator())
        #endif

        if engine.state == .running || engine.state == .paused {
            let pauseTitle = engine.state == .running ? "一時停止" : "再開"
            let pauseItem = NSMenuItem(title: pauseTitle, action: #selector(togglePause), keyEquivalent: "")
            pauseItem.target = self
            menu.addItem(pauseItem)
            let stopItem = NSMenuItem(title: "停止", action: #selector(stop), keyEquivalent: "")
            stopItem.target = self
            menu.addItem(stopItem)
            menu.addItem(.separator())
        }

        let quitItem = NSMenuItem(title: "終了", action: #selector(quit), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)
    }

    // MARK: - Actions

    @objc private func startDebug() {
        timer.start(seconds: 10)
    }

    @objc private func togglePause() {
        timer.togglePause()
    }

    @objc private func stop() {
        timer.stop()
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }

    /// 動作確認用に、実行中は残り時間をアイコンの横に出す。Phase 6 でミニゲージに置き換える。
    func updateButton() {
        let title: String
        switch engine.state {
        case .running: title = " " + TimeText.format(engine.remaining)
        case .paused: title = " " + TimeText.format(engine.remaining) + " ⏸"
        case .finished: title = " 0"
        case .idle: title = ""
        }
        if statusItem.button?.title != title {
            statusItem.button?.title = title
        }
    }
}
