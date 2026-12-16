import Foundation

/// UserDefaults（@AppStorage）のキー名と既定値。キー名はここ以外に書かない。
enum SettingsKey {
    // 表示オプション（SPEC 3.3）
    static let showRing = "showRing"
    static let showNumber = "showNumber"
    static let overlayNumberOnRing = "overlayNumberOnRing"
    static let showTopBar = "showTopBar"
    static let showDepletedOutline = "showDepletedOutline"
    static let blinkInRedZone = "blinkInRedZone"
    static let playEndSound = "playEndSound"
    static let lockPosition = "lockPosition"
    static let launchAtLogin = "launchAtLogin"

    // 詳細設定（SPEC 3.4）
    static let colorSteps = "colorSteps"
    static let opacity = "opacity"
    static let redZoneRatio = "redZoneRatio"
    static let maxDurationMinutes = "maxDurationMinutes"
    static let presetMinutes = "presetMinutes"
    static let ringSize = "ringSize"

    // ウィンドウ位置（SPEC 5.2 / 7）
    static let ringPositions = "ringPositions"
    static let numberPositions = "numberPositions"
}

/// 設定の既定値。
enum SettingsDefault {
    static let showRing = true
    static let showNumber = true
    static let overlayNumberOnRing = true
    static let showTopBar = false
    static let showDepletedOutline = false
    static let blinkInRedZone = true
    static let playEndSound = true
    static let lockPosition = false
    static let launchAtLogin = false

    static let colorSteps = 10
    static let opacity = 0.85
    static let redZoneRatio = 0.10
    static let maxDurationMinutes = 60
    static let presetMinutes = [5, 10, 15, 25, 30, 60]
    static let presets = PresetList(presetMinutes)
    static let ringSize = "M"
}
