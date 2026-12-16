import Foundation

/// 残り時間の表示文字列。
enum TimeText {
    /// 1分以上は `m:ss`、1分未満は秒数のみ。端数は切り上げる（開始直後に 10:00 と出るように）。
    static func format(_ remaining: TimeInterval) -> String {
        let total = Int(max(0, remaining).rounded(.up))
        guard total >= 60 else { return "\(total)" }
        let minutes = total / 60
        let seconds = total % 60
        return "\(minutes):" + (seconds < 10 ? "0\(seconds)" : "\(seconds)")
    }
}
