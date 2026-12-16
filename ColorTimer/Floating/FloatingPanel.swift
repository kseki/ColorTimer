import AppKit
import SwiftUI

/// 透過・枠なし・最前面で、フォーカスを奪わないパネル（SPEC 5.1）。
final class FloatingPanel: NSPanel {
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
        // D&D による移動は Phase 5 で入れる。それまではクリックを下のウィンドウに通す。
        ignoresMouseEvents = true
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    /// SwiftUI の View を中身にする。
    func setContent(_ view: some View) {
        let hosting = NSHostingView(rootView: view)
        hosting.sizingOptions = []
        hosting.layer?.backgroundColor = .clear
        contentView = hosting
    }
}
