import AppKit

/// 右クリックの表示オプション（SPEC 3.3）の項目を組み立てる。
@MainActor
enum OptionsMenuBuilder {
    struct Toggle {
        let title: String
        let key: String
        let fallback: Bool
    }

    /// 表示オプションのトグル。上から SPEC 3.3 の表の順。
    static let displayToggles: [Toggle] = [
        Toggle(title: "リングを表示", key: SettingsKey.showRing, fallback: SettingsDefault.showRing),
        Toggle(title: "数字を表示", key: SettingsKey.showNumber, fallback: SettingsDefault.showNumber),
        Toggle(
            title: "数字をリングに重ねる",
            key: SettingsKey.overlayNumberOnRing,
            fallback: SettingsDefault.overlayNumberOnRing
        ),
        Toggle(title: "上端バーを表示", key: SettingsKey.showTopBar, fallback: SettingsDefault.showTopBar),
        Toggle(
            title: "減った部分の枠を残す",
            key: SettingsKey.showDepletedOutline,
            fallback: SettingsDefault.showDepletedOutline
        ),
        Toggle(title: "赤ゾーンで点滅", key: SettingsKey.blinkInRedZone, fallback: SettingsDefault.blinkInRedZone),
        Toggle(title: "終了音", key: SettingsKey.playEndSound, fallback: SettingsDefault.playEndSound),
        Toggle(title: "位置をロック", key: SettingsKey.lockPosition, fallback: SettingsDefault.lockPosition),
    ]

    static let launchAtLoginToggle = Toggle(
        title: "ログイン時に起動",
        key: SettingsKey.launchAtLogin,
        fallback: SettingsDefault.launchAtLogin
    )

    static func toggleItem(_ toggle: Toggle) -> NSMenuItem {
        let item = NSMenuItem()
        item.view = ToggleMenuItemView(title: toggle.title, key: toggle.key, fallback: toggle.fallback)
        return item
    }
}
