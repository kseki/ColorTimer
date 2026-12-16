import Foundation

/// 点滅と終了時のフラッシュのタイミング（SPEC 4.2 / 4.4）。
enum IndicatorEffects {
    /// 赤ゾーンの点滅の周期（秒）。
    static let blinkPeriod = 0.8
    /// 点滅で暗くするときの不透明度の倍率。
    static let blinkDimFactor = 0.2
    /// 終了時のフラッシュの回数と、1 回の点灯・消灯それぞれの長さ（秒）。3 回で 1.5 秒。
    static let flashCount = 3
    static let flashStep = 0.25

    /// 点滅の「暗い側」の時間帯か。残り時間をもとにするので、表示の更新間隔に関係なく一定の周期になる。
    static func isBlinkDimPhase(remaining: TimeInterval) -> Bool {
        let phase = remaining.truncatingRemainder(dividingBy: blinkPeriod)
        return phase < blinkPeriod / 2
    }

    /// 終了からの経過時間で、フラッシュが点灯しているか。3 回点滅したあとは消えたまま。
    static func isFlashOn(timeSinceFinish elapsed: TimeInterval) -> Bool {
        guard elapsed >= 0, elapsed < flashStep * 2 * Double(flashCount) else { return false }
        return Int(elapsed / flashStep).isMultiple(of: 2)
    }
}
