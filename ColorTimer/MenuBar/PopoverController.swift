import AppKit
import SwiftUI

/// 設定パネル（NSPopover）の表示と、Esc キーの検知。
@MainActor
final class PopoverController: NSObject, NSPopoverDelegate {
    private let popover = NSPopover()
    private let timer: TimerController
    private let model: IndicatorModel
    private var keyMonitor: Any?
    private var escapeSignal = 0
    private var isDragging = false

    /// Esc のキーコード。
    private static let escapeKeyCode: UInt16 = 53

    init(timer: TimerController, model: IndicatorModel) {
        self.timer = timer
        self.model = model
        super.init()
        popover.behavior = .transient
        popover.animates = true
        popover.delegate = self
        render()
    }

    var isShown: Bool { popover.isShown }

    func show(relativeTo button: NSStatusBarButton) {
        render()
        NSApp.activate()
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        popover.contentViewController?.view.window?.makeKey()
        startKeyMonitor()
    }

    func close() {
        popover.performClose(nil)
    }

    // MARK: - NSPopoverDelegate

    func popoverDidClose(_: Notification) {
        stopKeyMonitor()
        isDragging = false
    }

    // MARK: - Private

    private func render() {
        let view = PopoverView(
            model: model,
            escapeSignal: escapeSignal,
            onStart: { [weak self] minutes in
                self?.timer.start(minutes: minutes)
                self?.close()
            },
            onTogglePause: { [weak self] in self?.timer.togglePause() },
            onStop: { [weak self] in self?.timer.stop() },
            onDraggingChange: { [weak self] dragging in self?.isDragging = dragging }
        )
        if let hosting = popover.contentViewController as? NSHostingController<PopoverView> {
            hosting.rootView = view
        } else {
            let hosting = NSHostingController(rootView: view)
            hosting.sizingOptions = .preferredContentSize
            popover.contentViewController = hosting
        }
    }

    /// ドラッグ中の Esc はドラッグのキャンセル、それ以外の Esc はパネルを閉じる。
    private func startKeyMonitor() {
        stopKeyMonitor()
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard event.keyCode == Self.escapeKeyCode else { return event }
            MainActor.assumeIsolated { self?.handleEscape() }
            return nil
        }
    }

    private func handleEscape() {
        if isDragging {
            escapeSignal += 1
            render()
        } else {
            close()
        }
    }

    private func stopKeyMonitor() {
        if let keyMonitor { NSEvent.removeMonitor(keyMonitor) }
        keyMonitor = nil
    }
}
