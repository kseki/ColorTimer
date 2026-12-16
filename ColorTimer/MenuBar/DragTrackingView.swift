import AppKit
import SwiftUI

/// ドラッグバーのマウス操作を AppKit で追跡する透明な View。
///
/// SwiftUI の DragGesture ではドラッグ中のキー入力がマウスを離すまで届かないため、
/// mouseDown から自前のイベントループで mouseDragged / mouseUp / keyDown を直接受け取る。
/// これでドラッグ中の Esc を確実に拾える。座標は左上原点（SwiftUI と同じ）。
struct DragTrackingRepresentable: NSViewRepresentable {
    let onBegin: (CGPoint) -> Void
    let onMove: (CGPoint) -> Void
    let onEscape: () -> Void
    let onEnd: (CGPoint) -> Void

    func makeNSView(context _: Context) -> DragTrackingView {
        let view = DragTrackingView()
        update(view)
        return view
    }

    func updateNSView(_ view: DragTrackingView, context _: Context) {
        update(view)
    }

    private func update(_ view: DragTrackingView) {
        view.onBegin = onBegin
        view.onMove = onMove
        view.onEscape = onEscape
        view.onEnd = onEnd
    }
}

final class DragTrackingView: NSView {
    var onBegin: ((CGPoint) -> Void)?
    var onMove: ((CGPoint) -> Void)?
    var onEscape: (() -> Void)?
    var onEnd: ((CGPoint) -> Void)?

    /// ドラッグ中かどうか。PopoverController が Esc でパネルを閉じるかの判定に使う。
    @MainActor private(set) static var isTracking = false

    private static let escapeKeyCode: UInt16 = 53

    override var isFlipped: Bool { true }

    override func acceptsFirstMouse(for _: NSEvent?) -> Bool { true }

    override func mouseDown(with event: NSEvent) {
        guard let window else { return }
        Self.isTracking = true
        defer { Self.isTracking = false }

        onBegin?(location(of: event))
        var escaped = false
        let mask: NSEvent.EventTypeMask = [.leftMouseDragged, .leftMouseUp, .keyDown]
        while let next = window.nextEvent(matching: mask) {
            switch next.type {
            case .leftMouseDragged:
                onMove?(location(of: next))
            case .keyDown where next.keyCode == Self.escapeKeyCode:
                if !escaped {
                    escaped = true
                    onEscape?()
                }
            case .leftMouseUp:
                onEnd?(location(of: next))
                return
            default:
                break
            }
        }
    }

    private func location(of event: NSEvent) -> CGPoint {
        convert(event.locationInWindow, from: nil)
    }
}
