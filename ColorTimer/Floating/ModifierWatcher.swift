import AppKit

/// ⌘ キーが押されているかを見張る（SPEC 5.3）。
///
/// global / local の flagsChanged モニタで検知する。global モニタはアクセシビリティの許可がないと
/// 届かないことがあるため、見張っている間は NSEvent.modifierFlags も 0.1 秒ごとに確認する。
@MainActor
final class ModifierWatcher {
    private(set) var isCommandDown = false
    var onChange: ((Bool) -> Void)?

    private var globalMonitor: Any?
    private var localMonitor: Any?
    private var pollTimer: Timer?

    var isWatching: Bool { pollTimer != nil }

    func start() {
        guard !isWatching else { return }
        globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: .flagsChanged) { [weak self] _ in
            MainActor.assumeIsolated { self?.check() }
        }
        localMonitor = NSEvent.addLocalMonitorForEvents(matching: .flagsChanged) { [weak self] event in
            MainActor.assumeIsolated { self?.check() }
            return event
        }
        let timer = Timer(timeInterval: 0.1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.check() }
        }
        RunLoop.main.add(timer, forMode: .common)
        pollTimer = timer
        check()
    }

    func stop() {
        if let globalMonitor { NSEvent.removeMonitor(globalMonitor) }
        if let localMonitor { NSEvent.removeMonitor(localMonitor) }
        globalMonitor = nil
        localMonitor = nil
        pollTimer?.invalidate()
        pollTimer = nil
        if isCommandDown {
            isCommandDown = false
            onChange?(false)
        }
    }

    private func check() {
        let down = NSEvent.modifierFlags.contains(.command)
        guard down != isCommandDown else { return }
        isCommandDown = down
        onChange?(down)
    }
}
