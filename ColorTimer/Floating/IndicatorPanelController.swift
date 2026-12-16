import AppKit
import SwiftUI

/// フローティングのリングと数字のウィンドウを管理する（SPEC 5）。
///
/// - 待機中は隠し、実行中（一時停止・終了直後を含む）だけ表示する
/// - リングと数字はそれぞれドラッグで動かせ、画面の端 12pt 以内で吸着する
/// - 「数字をリングに重ねる」が ON なら、数字はリングの中央に固定し、どちらを掴んでも一緒に動く
/// - 位置はディスプレイごとに保存し、起動時に復元する
/// - 「位置をロック」が ON ならクリックを下に通す。⌘ を押している間だけ動かせる
@MainActor
final class IndicatorPanelController {
    private let model: IndicatorModel
    private let ringPanel: FloatingPanel
    private let numberPanel: FloatingPanel
    private let topBarPanel: FloatingPanel
    private let defaults: UserDefaults
    private let modifiers = ModifierWatcher()

    /// 現在のリング・数字の位置（左下、グローバル座標）。nil なら保存値か既定位置を使う。
    private var ringOrigin: CGPoint?
    private var numberOrigin: CGPoint?
    private var screenObserver: NSObjectProtocol?

    /// 画面の端からの余白（既定位置用）。
    private let screenMargin: CGFloat = 24
    /// 重ねないときの、リングと数字のすき間（既定位置用）。
    private let numberGap: CGFloat = 8

    init(model: IndicatorModel, defaults: UserDefaults = .standard) {
        self.model = model
        self.defaults = defaults
        ringPanel = FloatingPanel(contentRect: .zero)
        numberPanel = FloatingPanel(contentRect: .zero)
        ringPanel.setContent(RingView(model: model))
        numberPanel.setContent(NumberView(model: model).frame(maxWidth: .infinity, maxHeight: .infinity))
        topBarPanel = FloatingPanel(contentRect: .zero)
        topBarPanel.setContent(TopBarView(model: model))
        // 上端バーは常にクリックを下に通し、動かせない（SPEC 5.4）。
        topBarPanel.ignoresMouseEvents = true

        ringPanel.onDrag = { [weak self] proposed in self?.dragRing(to: proposed) ?? proposed }
        ringPanel.onDragEnd = { [weak self] in self?.saveRingPosition() }
        numberPanel.onDrag = { [weak self] proposed in self?.dragNumber(to: proposed) ?? proposed }
        numberPanel.onDragEnd = { [weak self] in self?.saveNumberPosition() }
        modifiers.onChange = { [weak self] _ in self?.updateMouseHandling() }

        screenObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.screensDidChange() }
        }
    }

    /// リング・数字・上端バーのどれかが表示される設定か。何もなければ更新頻度を落とす。
    var isAnyIndicatorEnabled: Bool {
        bool(SettingsKey.showRing, SettingsDefault.showRing) || bool(SettingsKey.showNumber, SettingsDefault.showNumber)
            || bool(SettingsKey.showTopBar, SettingsDefault.showTopBar)
    }

    /// 状態と設定に合わせて表示・非表示と位置を更新する。
    func refresh() {
        let isActive = model.state != .idle
        let showRing = isActive && bool(SettingsKey.showRing, SettingsDefault.showRing)
        let showNumber = isActive && bool(SettingsKey.showNumber, SettingsDefault.showNumber)
        let showTopBar = isActive && bool(SettingsKey.showTopBar, SettingsDefault.showTopBar)

        layoutPanels()
        setVisible(ringPanel, showRing)
        setVisible(numberPanel, showNumber)
        setVisible(topBarPanel, showTopBar)

        if (showRing || showNumber) && isLocked {
            modifiers.start()
        } else {
            modifiers.stop()
        }
        updateMouseHandling()
    }

    // MARK: - Layout

    private var isOverlay: Bool {
        bool(SettingsKey.overlayNumberOnRing, SettingsDefault.overlayNumberOnRing)
    }

    private var isLocked: Bool {
        bool(SettingsKey.lockPosition, SettingsDefault.lockPosition)
    }

    private var ringSizeSetting: String {
        SettingsRange.ringSize(defaults.string(forKey: SettingsKey.ringSize) ?? SettingsDefault.ringSize)
    }

    private var ringSize: CGSize {
        let diameter = IndicatorStyle.diameter(forSize: ringSizeSetting)
        return CGSize(width: diameter, height: diameter)
    }

    /// 数字のウィンドウは「60:00」が入る大きさにする。
    private var numberSize: CGSize {
        let fontSize = NumberView.fontSize(forRingSize: ringSizeSetting)
        return CGSize(width: (fontSize * 3.4).rounded(), height: (fontSize * 1.5).rounded())
    }

    private func layoutPanels() {
        let ringFrame = CGRect(origin: currentRingOrigin(), size: ringSize)
        setFrame(ringPanel, ringFrame)
        setFrame(numberPanel, CGRect(origin: currentNumberOrigin(ringFrame: ringFrame), size: numberSize))
        setFrame(topBarPanel, topBarFrame())
    }

    /// 上端バーの高さと、画面幅に対する割合（SPEC 5.4）。
    private let topBarHeight: CGFloat = 6
    private let topBarWidthRatio: CGFloat = 0.94

    /// メイン画面の上端、メニューバーの直下。
    private func topBarFrame() -> CGRect {
        guard let screen = NSScreen.screens.first else { return .zero }
        let width = (screen.frame.width * topBarWidthRatio).rounded()
        return CGRect(
            x: screen.frame.midX - width / 2,
            y: screen.visibleFrame.maxY - topBarHeight,
            width: width,
            height: topBarHeight
        )
    }

    private func currentRingOrigin() -> CGPoint {
        if let ringOrigin { return ringOrigin }
        let origin = restoredOrigin(key: SettingsKey.ringPositions, size: ringSize) ?? defaultRingOrigin()
        ringOrigin = origin
        return origin
    }

    private func currentNumberOrigin(ringFrame: CGRect) -> CGPoint {
        if isOverlay { return centeredNumberOrigin(in: ringFrame) }
        if let numberOrigin { return numberOrigin }
        let origin =
            restoredOrigin(key: SettingsKey.numberPositions, size: numberSize)
            ?? CGPoint(x: ringFrame.midX - numberSize.width / 2, y: ringFrame.minY - numberSize.height - numberGap)
        numberOrigin = origin
        return origin
    }

    private func centeredNumberOrigin(in ringFrame: CGRect) -> CGPoint {
        CGPoint(x: ringFrame.midX - numberSize.width / 2, y: ringFrame.midY - numberSize.height / 2)
    }

    /// メイン画面の右上付近（SPEC 5.2 の既定位置）。
    private func defaultRingOrigin() -> CGPoint {
        let visible = NSScreen.screens.first?.visibleFrame ?? CGRect(x: 0, y: 0, width: 1440, height: 900)
        return CGPoint(
            x: visible.maxX - ringSize.width - screenMargin, y: visible.maxY - ringSize.height - screenMargin)
    }

    private func restoredOrigin(key: String, size: CGSize) -> CGPoint? {
        guard let positions = DisplayPositions(json: defaults.string(forKey: key)),
            let restored = positions.restore(on: Self.displays())
        else { return nil }
        return EdgeSnapping.clampedOrigin(
            of: CGRect(origin: restored.origin, size: size), into: restored.display.visibleFrame)
    }

    private func screensDidChange() {
        ringOrigin = nil
        numberOrigin = nil
        layoutPanels()
    }

    // MARK: - Dragging

    private func dragRing(to proposed: CGPoint) -> CGPoint {
        let origin = snapped(CGRect(origin: proposed, size: ringSize))
        ringOrigin = origin
        if isOverlay {
            setFrame(
                numberPanel,
                CGRect(origin: centeredNumberOrigin(in: CGRect(origin: origin, size: ringSize)), size: numberSize))
        }
        return origin
    }

    private func dragNumber(to proposed: CGPoint) -> CGPoint {
        guard isOverlay else {
            let origin = snapped(CGRect(origin: proposed, size: numberSize))
            numberOrigin = origin
            return origin
        }
        // 重ねているときは、数字を掴んでもリングごと動かす。
        let offset = CGPoint(
            x: ringPanel.frame.minX - numberPanel.frame.minX,
            y: ringPanel.frame.minY - numberPanel.frame.minY
        )
        let ring = dragRing(to: CGPoint(x: proposed.x + offset.x, y: proposed.y + offset.y))
        setFrame(ringPanel, CGRect(origin: ring, size: ringSize))
        return centeredNumberOrigin(in: CGRect(origin: ring, size: ringSize))
    }

    /// ウィンドウの中心があるディスプレイの、メニューバーと Dock を除いた範囲の端に吸着させる。
    private func snapped(_ frame: CGRect) -> CGPoint {
        let center = CGPoint(x: frame.midX, y: frame.midY)
        let display = Self.displays().first { $0.frame.contains(center) } ?? Self.displays().first { $0.isMain }
        guard let display else { return frame.origin }
        return EdgeSnapping.snappedOrigin(of: frame, to: display.visibleFrame)
    }

    private func saveRingPosition() {
        save(origin: ringPanel.frame.origin, size: ringSize, key: SettingsKey.ringPositions)
    }

    private func saveNumberPosition() {
        if isOverlay {
            saveRingPosition()
        } else {
            save(origin: numberPanel.frame.origin, size: numberSize, key: SettingsKey.numberPositions)
        }
    }

    private func save(origin: CGPoint, size: CGSize, key: String) {
        let center = CGPoint(x: origin.x + size.width / 2, y: origin.y + size.height / 2)
        let displays = Self.displays()
        guard let display = displays.first(where: { $0.frame.contains(center) }) ?? displays.first(where: { $0.isMain })
        else { return }
        var positions = DisplayPositions(json: defaults.string(forKey: key)) ?? DisplayPositions()
        positions.record(origin: origin, on: display)
        defaults.set(positions.json, forKey: key)
    }

    // MARK: - Lock

    /// ロック中はクリックを下に通す。⌘ を押している間だけ掴めるようにし、薄い枠を出す。
    private func updateMouseHandling() {
        let movable = !isLocked || modifiers.isCommandDown
        let hint = isLocked && modifiers.isCommandDown
        for panel in [ringPanel, numberPanel] {
            if panel.ignoresMouseEvents == movable { panel.ignoresMouseEvents = !movable }
            panel.showsMoveHint = hint
        }
    }

    // MARK: - Helpers

    private func setFrame(_ panel: NSPanel, _ frame: CGRect) {
        if panel.frame != frame { panel.setFrame(frame, display: true) }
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

    /// 接続中のディスプレイ。メイン画面はメニューバーのある画面（NSScreen.screens の先頭）。
    private static func displays() -> [DisplayInfo] {
        let main = NSScreen.screens.first
        return NSScreen.screens.compactMap { screen in
            guard let number = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber
            else { return nil }
            return DisplayInfo(
                id: number.uint32Value,
                frame: screen.frame,
                visibleFrame: screen.visibleFrame,
                isMain: screen == main
            )
        }
    }
}
