import AppKit
import SwiftUI

/// フローティングのリングと数字のウィンドウを管理する。
///
/// 待機中は隠し、実行中（一時停止・終了直後を含む）だけ表示する。
/// 「数字をリングに重ねる」が ON なら、数字はリングの中央に置く。
@MainActor
final class IndicatorPanelController {
    private let model: IndicatorModel
    private let ringPanel: FloatingPanel
    private let numberPanel: FloatingPanel
    private let defaults: UserDefaults

    /// 画面の端からの余白（初期位置用）。
    private let screenMargin: CGFloat = 24

    init(model: IndicatorModel, defaults: UserDefaults = .standard) {
        self.model = model
        self.defaults = defaults
        ringPanel = FloatingPanel(contentRect: .zero)
        numberPanel = FloatingPanel(contentRect: .zero)
        ringPanel.setContent(RingView(model: model))
        numberPanel.setContent(NumberView(model: model).frame(maxWidth: .infinity, maxHeight: .infinity))
    }

    /// リングか数字のどちらかが表示される設定か。何もなければ更新頻度を落とす。
    var isAnyIndicatorEnabled: Bool {
        bool(SettingsKey.showRing, SettingsDefault.showRing) || bool(SettingsKey.showNumber, SettingsDefault.showNumber)
    }

    /// 状態と設定に合わせて表示・非表示と位置を更新する。
    func refresh() {
        let isActive = model.state != .idle
        let showRing = isActive && bool(SettingsKey.showRing, SettingsDefault.showRing)
        let showNumber = isActive && bool(SettingsKey.showNumber, SettingsDefault.showNumber)

        layoutPanels()
        setVisible(ringPanel, showRing)
        setVisible(numberPanel, showNumber)
    }

    private func layoutPanels() {
        let ringSize = defaults.string(forKey: SettingsKey.ringSize) ?? SettingsDefault.ringSize
        let diameter = IndicatorStyle.diameter(forSize: ringSize)
        let ringFrame = NSRect(
            origin: defaultRingOrigin(diameter: diameter), size: NSSize(width: diameter, height: diameter))
        if ringPanel.frame != ringFrame {
            ringPanel.setFrame(ringFrame, display: false)
        }

        // 数字のウィンドウは「60:00」が入る大きさにする。
        let fontSize = NumberView.fontSize(forRingSize: ringSize)
        let numberSize = NSSize(width: (fontSize * 3.4).rounded(), height: (fontSize * 1.5).rounded())
        let overlay = bool(SettingsKey.overlayNumberOnRing, SettingsDefault.overlayNumberOnRing)
        let numberOrigin: NSPoint
        if overlay {
            numberOrigin = NSPoint(x: ringFrame.midX - numberSize.width / 2, y: ringFrame.midY - numberSize.height / 2)
        } else {
            // 重ねない場合の初期位置はリングの下。D&D での配置は Phase 5 で入れる。
            numberOrigin = NSPoint(x: ringFrame.midX - numberSize.width / 2, y: ringFrame.minY - numberSize.height - 8)
        }
        let numberFrame = NSRect(origin: numberOrigin, size: numberSize)
        if numberPanel.frame != numberFrame {
            numberPanel.setFrame(numberFrame, display: false)
        }
    }

    /// メイン画面の右上付近（SPEC 5.2 の既定位置）。
    private func defaultRingOrigin(diameter: CGFloat) -> NSPoint {
        let visible = NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        return NSPoint(
            x: visible.maxX - diameter - screenMargin,
            y: visible.maxY - diameter - screenMargin
        )
    }

    private func setVisible(_ panel: NSPanel, _ visible: Bool) {
        if visible, !panel.isVisible {
            panel.orderFrontRegardless()
        } else if !visible, panel.isVisible {
            panel.orderOut(nil)
        }
    }

    private func bool(_ key: String, _ fallback: Bool) -> Bool {
        defaults.object(forKey: key) as? Bool ?? fallback
    }
}
