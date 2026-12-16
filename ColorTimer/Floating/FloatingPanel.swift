import AppKit
import SwiftUI

/// 透過・枠なし・最前面で、フォーカスを奪わないパネル（SPEC 5.1）。ドラッグで移動できる（SPEC 5.2）。
final class FloatingPanel: NSPanel {
    /// ドラッグ中、移動先の候補（左下の座標）を受け取り、実際に置く位置（吸着後）を返す。
    var onDrag: ((CGPoint) -> CGPoint)?
    /// ドラッグを終えたとき。
    var onDragEnd: (() -> Void)?

    init(contentRect: NSRect) {
        super.init(
            contentRect: contentRect,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: true
        )
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        level = .floating
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        isMovable = false
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    /// SwiftUI の View を中身にする。
    func setContent(_ view: some View) {
        let hosting = NSHostingView(rootView: view)
        hosting.sizingOptions = []
        hosting.wantsLayer = true
        hosting.layer?.backgroundColor = .clear
        contentView = hosting
    }

    /// 移動できることを示す薄い枠（⌘ で一時的にロックを解除している間に出す）。
    var showsMoveHint = false {
        didSet {
            guard showsMoveHint != oldValue, let layer = contentView?.layer else { return }
            layer.borderWidth = showsMoveHint ? 1 : 0
            layer.borderColor = NSColor.white.withAlphaComponent(0.5).cgColor
            layer.cornerRadius = 6
            layer.backgroundColor = showsMoveHint ? NSColor.black.withAlphaComponent(0.08).cgColor : .clear
        }
    }

    override func sendEvent(_ event: NSEvent) {
        if event.type == .leftMouseDown, onDrag != nil {
            trackDrag()
            return
        }
        super.sendEvent(event)
    }

    /// mouseUp まで自前でイベントを受け取り、ウィンドウを動かす。
    private func trackDrag() {
        let startMouse = NSEvent.mouseLocation
        let startOrigin = frame.origin
        var moved = false
        while let next = nextEvent(matching: [.leftMouseDragged, .leftMouseUp]) {
            if next.type == .leftMouseUp { break }
            let mouse = NSEvent.mouseLocation
            let proposed = CGPoint(x: startOrigin.x + mouse.x - startMouse.x, y: startOrigin.y + mouse.y - startMouse.y)
            let origin = onDrag?(proposed) ?? proposed
            setFrameOrigin(origin)
            moved = true
        }
        if moved { onDragEnd?() }
    }
}
