import AppKit
import SwiftUI

/// 設定パネル（NSPopover）の表示。Esc でパネルを閉じる（ドラッグ中の Esc はドラッグのキャンセル）。
@MainActor
final class PopoverController: NSObject, NSPopoverDelegate {
    private let popover = NSPopover()
    private let timer: TimerController
    private let model: IndicatorModel
    private var keyMonitor: Any?

    /// Esc のキーコード。
    private static let escapeKeyCode: UInt16 = 53

    init(timer: TimerController, model: IndicatorModel) {
        self.timer = timer
        self.model = model
        super.init()
        popover.behavior = .transient
        popover.animates = true
        popover.delegate = self
        let hosting = NSHostingController(
            rootView: PopoverView(
                model: model,
                onStart: { [weak self] minutes in
                    self?.timer.start(minutes: minutes)
                    self?.close()
                },
                onTogglePause: { [weak self] in self?.timer.togglePause() },
                onStop: { [weak self] in self?.timer.stop() }
            )
        )
        hosting.sizingOptions = .preferredContentSize
        popover.contentViewController = hosting
    }

    var isShown: Bool { popover.isShown }

    func show(relativeTo button: NSStatusBarButton) {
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
    }

    // MARK: - Private

    private func startKeyMonitor() {
        stopKeyMonitor()
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard event.keyCode == Self.escapeKeyCode else { return event }
            // ドラッグ中の Esc は DragTrackingView が受け取ってキャンセルに使う。
            let shouldClose = MainActor.assumeIsolated { () -> Bool in
                guard !DragTrackingView.isTracking else { return false }
                self?.close()
                return true
            }
            return shouldClose ? nil : event
        }
    }

    private func stopKeyMonitor() {
        if let keyMonitor { NSEvent.removeMonitor(keyMonitor) }
        keyMonitor = nil
    }
}
