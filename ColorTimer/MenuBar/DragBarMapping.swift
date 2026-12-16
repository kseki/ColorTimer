import Foundation

/// ドラッグバー上の位置と時間（分）の対応（SPEC 3.2）。
///
/// 左端 = 1分、右端 = 最大時間。1分刻みでスナップする。
struct DragBarMapping: Equatable, Sendable {
    static let minMinutes = 1

    let width: Double
    let maxMinutes: Int

    init(width: Double, maxMinutes: Int) {
        self.width = max(1, width)
        self.maxMinutes = max(Self.minMinutes, maxMinutes)
    }

    /// バーの左端からの位置 x（pt）に対応する分。バーの外側は端の値に丸める。
    func minutes(atX x: Double) -> Int {
        let fraction = min(1, max(0, x / width))
        let span = Double(maxMinutes - Self.minMinutes)
        return Self.minMinutes + Int((fraction * span).rounded())
    }

    /// 分に対応するバーの位置 x（pt）。プレビューの幅に使う。
    func x(forMinutes minutes: Int) -> Double {
        let clamped = min(maxMinutes, max(Self.minMinutes, minutes))
        guard maxMinutes > Self.minMinutes else { return width }
        return width * Double(clamped - Self.minMinutes) / Double(maxMinutes - Self.minMinutes)
    }
}

/// ドラッグ操作の結果。
enum DragBarOutcome: Equatable, Sendable {
    /// この分数でスタートする。
    case start(minutes: Int)
    /// キャンセル（Esc、またはバーの外で離した）。
    case cancel
}

/// ドラッグの状態遷移。UI から切り離してテストできるようにしている。
struct DragBarSession: Equatable, Sendable {
    let mapping: DragBarMapping
    /// バーの外とみなすまでの余裕（pt）。少しはみ出しただけでキャンセルにならないようにする。
    let tolerance: Double
    let height: Double

    private(set) var minutes: Int
    private(set) var isInside = true
    private(set) var isCancelled = false

    init(mapping: DragBarMapping, height: Double, tolerance: Double = 8, startX: Double) {
        self.mapping = mapping
        self.height = height
        self.tolerance = tolerance
        minutes = mapping.minutes(atX: startX)
    }

    /// ポインタが動いた。
    mutating func move(toX x: Double, y: Double) {
        guard !isCancelled else { return }
        isInside = contains(x: x, y: y)
        if isInside { minutes = mapping.minutes(atX: x) }
    }

    /// Esc が押された。
    mutating func cancel() {
        isCancelled = true
    }

    /// マウスを離した。
    func release(atX x: Double, y: Double) -> DragBarOutcome {
        guard !isCancelled, contains(x: x, y: y) else { return .cancel }
        return .start(minutes: mapping.minutes(atX: x))
    }

    private func contains(x: Double, y: Double) -> Bool {
        x >= -tolerance && x <= mapping.width + tolerance && y >= -tolerance && y <= height + tolerance
    }
}
