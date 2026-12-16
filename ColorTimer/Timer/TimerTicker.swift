import Foundation

/// TimerEngine を一定間隔で更新し、終了と残り時間の変化を通知する。
@MainActor
final class TimerTicker {
    private let engine: TimerEngine
    private var timer: Timer?
    private var lastLoggedText: String?
    private var finishResetTask: Task<Void, Never>?

    /// インジケーターが何か表示されているか。false なら 1Hz に落とす。
    var isIndicatorVisible = true {
        didSet { reschedule() }
    }

    /// 更新のたびに呼ばれる。
    var onRefresh: (() -> Void)?
    /// 終了したときに一度だけ呼ばれる（終了音など）。
    var onFinish: (() -> Void)?

    /// 終了時の演出が済んで待機状態に戻るまでの時間（SPEC 4.4）。
    static let finishHoldDuration: Duration = .seconds(1.5)

    init(engine: TimerEngine) {
        self.engine = engine
        engine.onFinish = { [weak self] in self?.handleFinish() }
    }

    /// 開始・一時停止・再開・停止のあとに呼ぶ。
    func stateDidChange() {
        finishResetTask?.cancel()
        lastLoggedText = nil
        Log.timer.info("状態: \(String(describing: self.engine.state), privacy: .public)")
        refresh()
        reschedule()
    }

    /// 今の時刻で更新する。
    func refresh() {
        engine.update()
        logRemainingIfChanged()
        onRefresh?()
    }

    private func reschedule() {
        timer?.invalidate()
        timer = nil
        guard
            let interval = TimerEngine.refreshInterval(
                state: engine.state,
                isIndicatorVisible: isIndicatorVisible
            )
        else { return }
        let timer = Timer(timeInterval: interval, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.refresh() }
        }
        timer.tolerance = interval * 0.1
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    private func logRemainingIfChanged() {
        guard engine.state == .running else { return }
        let text = TimeText.format(engine.remaining)
        guard text != lastLoggedText else { return }
        lastLoggedText = text
        Log.timer.info("残り \(text, privacy: .public)")
    }

    private func handleFinish() {
        Log.timer.info("終了")
        onFinish?()
        reschedule()
        finishResetTask = Task { [weak self] in
            try? await Task.sleep(for: Self.finishHoldDuration)
            guard !Task.isCancelled, let self else { return }
            engine.acknowledgeFinish()
            Log.timer.info("待機状態に戻りました")
            reschedule()
            onRefresh?()
        }
    }
}
