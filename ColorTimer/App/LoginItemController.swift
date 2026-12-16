import ServiceManagement

/// 「ログイン時に起動」の設定と、macOS のログイン項目の登録を同期する。
@MainActor
final class LoginItemController {
    private let defaults: UserDefaults
    private var isSyncing = false

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    /// 起動時に、システム設定側の状態（ユーザーが外したかどうか）を設定に反映する。
    func loadFromSystem() {
        let enabled = SMAppService.mainApp.status == .enabled
        isSyncing = true
        defaults.set(enabled, forKey: SettingsKey.launchAtLogin)
        isSyncing = false
    }

    /// 設定が変わったら、ログイン項目に登録・解除する。失敗したら設定を元に戻す。
    func settingsDidChange() {
        guard !isSyncing else { return }
        let wanted = defaults.object(forKey: SettingsKey.launchAtLogin) as? Bool ?? SettingsDefault.launchAtLogin
        let service = SMAppService.mainApp
        let current = service.status == .enabled
        guard wanted != current else { return }
        do {
            if wanted {
                try service.register()
            } else {
                try service.unregister()
            }
            Log.app.info("ログイン時に起動: \(wanted, privacy: .public)")
        } catch {
            Log.app.error("ログイン項目の変更に失敗: \(error.localizedDescription, privacy: .public)")
            isSyncing = true
            defaults.set(service.status == .enabled, forKey: SettingsKey.launchAtLogin)
            isSyncing = false
        }
    }
}
