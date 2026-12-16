import Foundation
import Observation

/// タイマーの状態。
enum TimerState: Equatable, Sendable {
    case idle
    case running
    case paused
    case finished
}

/// カウントダウンの状態管理。
///
/// 残り時間は終了時刻（`Date`）から毎回計算し、tick を積算しない。
/// そのためスリープから復帰しても正しい値になる。現在時刻は `now` で注入する。
@MainActor
@Observable
final class TimerEngine {
    /// 現在の状態。
    private(set) var state: TimerState = .idle
    /// 設定時間（秒）。idle のときは 0。
    private(set) var duration: TimeInterval = 0
    /// running 中の終了時刻。
    private(set) var endDate: Date?
    /// paused 中に止めた時点の残り時間。
    private var pausedRemaining: TimeInterval?
    /// finished になった時刻。終了時の演出のタイミングに使う。
    private(set) var finishedAt: Date?

    @ObservationIgnored private let now: () -> Date

    /// 終了したときに一度だけ呼ばれる。
    @ObservationIgnored var onFinish: (() -> Void)?

    init(now: @escaping () -> Date = Date.init) {
        self.now = now
    }

    /// 残り時間（秒）。0 未満にはならない。
    var remaining: TimeInterval {
        switch state {
        case .idle, .finished:
            return 0
        case .paused:
            return pausedRemaining ?? 0
        case .running:
            guard let endDate else { return 0 }
            return max(0, endDate.timeIntervalSince(now()))
        }
    }

    /// 残り時間の割合（1 = 開始直後、0 = 終了）。
    var fractionRemaining: Double {
        guard duration > 0 else { return 0 }
        return min(1, max(0, remaining / duration))
    }

    /// 指定した秒数でスタートする。どの状態からでも、新しい時間でスタートし直す。
    /// 0 以下の値は無視する。
    func start(duration: TimeInterval) {
        guard duration > 0 else { return }
        self.duration = duration
        endDate = now().addingTimeInterval(duration)
        pausedRemaining = nil
        state = .running
    }

    /// 一時停止する。running のときだけ効く。
    func pause() {
        guard state == .running else { return }
        pausedRemaining = remaining
        endDate = nil
        state = .paused
    }

    /// 再開する。paused のときだけ効く。
    func resume() {
        guard state == .paused, let pausedRemaining else { return }
        endDate = now().addingTimeInterval(pausedRemaining)
        self.pausedRemaining = nil
        state = .running
    }

    /// 一時停止と再開を切り替える。
    func togglePause() {
        switch state {
        case .running: pause()
        case .paused: resume()
        case .idle, .finished: break
        }
    }

    /// 停止して待機状態に戻す。
    func stop() {
        reset()
    }

    /// 終了後の演出が済んだら呼び、待機状態に戻す。finished のときだけ効く。
    func acknowledgeFinish() {
        guard state == .finished else { return }
        reset()
    }

    /// 現在時刻で状態を更新する。終了時刻を過ぎていれば finished にする。
    /// 表示更新のたび、およびスリープ復帰時に呼ぶ。
    /// - Returns: この呼び出しで終了した場合は true。
    @discardableResult
    func update() -> Bool {
        guard state == .running, let endDate, now() >= endDate else { return false }
        self.endDate = nil
        finishedAt = now()
        state = .finished
        onFinish?()
        return true
    }

    /// finished になってからの経過時間（秒）。finished 以外では nil。
    var timeSinceFinish: TimeInterval? {
        guard state == .finished, let finishedAt else { return nil }
        return max(0, now().timeIntervalSince(finishedAt))
    }

    /// 表示更新の間隔（秒）。running 中は 10Hz、インジケーターが何も見えていなければ 1Hz。
    /// finished の間は終了時のフラッシュのために 10Hz。それ以外は更新不要なので nil。
    static func refreshInterval(state: TimerState, isIndicatorVisible: Bool) -> TimeInterval? {
        switch state {
        case .running: isIndicatorVisible ? 0.1 : 1.0
        case .finished: 0.1
        case .idle, .paused: nil
        }
    }

    private func reset() {
        state = .idle
        duration = 0
        endDate = nil
        pausedRemaining = nil
        finishedAt = nil
    }
}
