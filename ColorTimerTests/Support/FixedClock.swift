import Foundation

/// テストから現在時刻を操作するための時計。
/// TimerEngine など「現在時刻を注入できる」ロジックに `now` を渡して使う。
final class FixedClock: @unchecked Sendable {
    private(set) var current: Date

    init(_ start: Date = Date(timeIntervalSinceReferenceDate: 0)) {
        current = start
    }

    /// 現在時刻を返す。`() -> Date` を受け取る引数にそのまま渡せる。
    func now() -> Date {
        current
    }

    /// 時計を進める。
    func advance(by seconds: TimeInterval) {
        current = current.addingTimeInterval(seconds)
    }
}
