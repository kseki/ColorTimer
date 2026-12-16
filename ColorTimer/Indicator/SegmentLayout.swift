import Foundation

/// セグメントの並びと点灯数の計算（SPEC 4.1 / 4.2）。
///
/// セグメントのインデックス 0 が「最後まで残る赤の端」。リングでは 12時の直後、上端バーでは左端になる。
/// インデックスが大きいほど緑側で、先に消える。
struct SegmentLayout: Equatable, Sendable {
    /// セグメント数（リング・バー共通で 60）。
    static let defaultCount = 60

    let count: Int
    let colorSteps: Int
    let redZoneCount: Int
    /// 各セグメントの色のインデックス（0 = 緑、colorSteps − 1 = 赤）。
    let colorIndices: [Int]

    /// - Parameters:
    ///   - count: セグメント数
    ///   - colorSteps: 色の段階数 k（4〜12）
    ///   - redZoneRatio: 末尾の赤ゾーンの割合（0.05〜0.25）
    init(count: Int = defaultCount, colorSteps: Int, redZoneRatio: Double) {
        let count = max(1, count)
        let steps = max(2, colorSteps)
        let red = min(count, max(1, Int((Double(count) * redZoneRatio).rounded())))
        self.count = count
        self.colorSteps = steps
        redZoneCount = red

        // 赤ゾーンはすべて最後の色。残りには、赤に近い側から「赤の手前の色」→…→緑を均等に割り当てる。
        let otherCount = count - red
        let otherColors = steps - 1
        colorIndices = (0..<count).map { index in
            guard index >= red else { return steps - 1 }
            let offset = index - red
            let band = offset * otherColors / max(1, otherCount)
            return (otherColors - 1) - band
        }
    }

    /// 残りの割合から点灯するセグメント数を返す。0 より大きければ最低 1 つ点灯する。
    func litCount(fractionRemaining: Double) -> Int {
        let clamped = min(1, max(0, fractionRemaining))
        // 浮動小数の誤差で 1 つ多く切り上がらないよう、わずかに引いてから切り上げる。
        return min(count, Int((clamped * Double(count) - 1e-9).rounded(.up)).clamped(to: 0...count))
    }

    /// 点灯数が赤ゾーンに入っているか。
    func isInRedZone(litCount: Int) -> Bool {
        litCount > 0 && litCount <= redZoneCount
    }
}

extension Comparable {
    func clamped(to range: ClosedRange<Self>) -> Self {
        min(range.upperBound, max(range.lowerBound, self))
    }
}
