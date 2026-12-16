import AppKit
import CoreGraphics
import Observation
import SwiftUI

/// ドラッグ中の Esc を View に伝えるための値。
@MainActor
@Observable
final class EscapeSignal {
    private(set) var count = 0

    func fire() {
        count += 1
    }
}

/// 設定パネル（NSPopover）の表示と、Esc キーの検知。
@MainActor
final class PopoverController: NSObject, NSPopoverDelegate {
    private let popover = NSPopover()
    private let timer: TimerController
    private let model: IndicatorModel
    private var keyMonitor: Any?
    private let escapeSignal = EscapeSignal()
    private var isDragging = false {
        didSet {
            guard isDragging != oldValue else { return }
            if isDragging {
                isDragCancelled = false
                startEscapePolling()
            } else {
                stopEscapePolling()
            }
        }
    }
    /// 今のドラッグが Esc でキャンセルされたか。View の状態とは別にここで持ち、離したときの判定に使う。
    private var isDragCancelled = false
    private var escapePollTimer: Timer?
    private var wasEscapeDown = false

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
            onDragFinish: { [weak self] minutes in self?.finishDrag(minutes: minutes) },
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

    /// ドラッグバーを離した。Esc でキャンセル済み、または離した瞬間に Esc が押されていれば始めない。
    private func finishDrag(minutes: Int) {
        if isDragCancelled || Self.isEscapeDown {
            Log.app.info("ドラッグはキャンセル済みのため開始しない")
            isDragCancelled = false
            return
        }
        timer.start(minutes: minutes)
        close()
    }

    private func handleEscape() {
        if isDragging {
            guard !isDragCancelled else { return }
            Log.app.info("ドラッグを Esc でキャンセル")
            isDragCancelled = true
            escapeSignal.fire()
        } else {
            close()
        }
    }

    /// ドラッグ中はキーイベントがパネルに届かないことがあるため、Esc の押下状態を直接見る。
    /// （CGEventSource のキー状態の読み取りは、アクセシビリティの許可なしで使える）
    private func startEscapePolling() {
        stopEscapePolling()
        wasEscapeDown = Self.isEscapeDown
        let timer = Timer(timeInterval: 1.0 / 60, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.pollEscape() }
        }
        RunLoop.main.add(timer, forMode: .common)
        escapePollTimer = timer
    }

    private func stopEscapePolling() {
        escapePollTimer?.invalidate()
        escapePollTimer = nil
    }

    private func pollEscape() {
        let isDown = Self.isEscapeDown
        defer { wasEscapeDown = isDown }
        guard isDown, !wasEscapeDown, isDragging else { return }
        handleEscape()
    }

    private static var isEscapeDown: Bool {
        CGEventSource.keyState(.combinedSessionState, key: CGKeyCode(escapeKeyCode))
    }

    private func stopKeyMonitor() {
        if let keyMonitor { NSEvent.removeMonitor(keyMonitor) }
        keyMonitor = nil
    }
}
