import AppKit

/// メニューバーのアイコン。左クリックで設定パネル、右クリックで表示オプション（SPEC 3.3）。
@MainActor
final class StatusItemController: NSObject, NSMenuDelegate {
    private let timer: TimerController
    private let popover: PopoverController
    private let settingsWindow: SettingsWindowController
    private let statusItem: NSStatusItem
    private let menu = NSMenu()

    private var engine: TimerEngine { timer.engine }

    init(timer: TimerController, popover: PopoverController, settingsWindow: SettingsWindowController) {
        self.timer = timer
        self.popover = popover
        self.settingsWindow = settingsWindow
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

        for toggle in OptionsMenuBuilder.displayToggles {
            menu.addItem(OptionsMenuBuilder.toggleItem(toggle))
        }

        if engine.state == .running || engine.state == .paused {
            menu.addItem(.separator())
            let pauseTitle = engine.state == .running ? "一時停止" : "再開"
            menu.addItem(actionItem(pauseTitle, #selector(togglePause)))
            menu.addItem(actionItem("停止", #selector(stop)))
        }

        menu.addItem(.separator())
        menu.addItem(actionItem("詳細設定…", #selector(openSettings), key: ","))
        menu.addItem(OptionsMenuBuilder.toggleItem(OptionsMenuBuilder.launchAtLoginToggle))
        #if DEBUG
            menu.addItem(actionItem("10秒でスタート（動作確認用）", #selector(startDebug)))
        #endif
        menu.addItem(actionItem("終了", #selector(quit), key: "q"))
    }

    private func actionItem(_ title: String, _ action: Selector, key: String = "") -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.target = self
        return item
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

    @objc private func openSettings() {
        settingsWindow.show()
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
