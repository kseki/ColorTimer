import SwiftUI

/// インジケーターの見た目に関する定数。
enum IndicatorStyle {
    /// 消えたセグメントを残すときの不透明度（SPEC 4.2）。
    static let depletedOpacity = 0.15
    /// 色の切り替わりのフェード時間（SPEC 4.2）。
    static let fadeDuration = 0.25
    /// 点滅とフラッシュの切り替えのフェード時間。周期が短いので速めにする。
    static let effectFadeDuration = 0.1

    /// セグメントの見え方を決める時間帯。
    enum SegmentPhase: Equatable {
        /// 通常。dimmed は点滅の暗い側。
        case normal(dimmed: Bool)
        /// 終了直後のフラッシュ中。flashOn は点灯している瞬間。
        case finished(flashOn: Bool)

        @MainActor
        init(model: IndicatorModel, isDimmed: Bool) {
            self = model.state == .finished ? .finished(flashOn: model.isFlashOn) : .normal(dimmed: isDimmed)
        }
    }

    /// セグメントの不透明度。リングと上端バーで共通。
    /// - 終了直後は全セグメントをフラッシュさせる
    /// - 点灯中のセグメントは、点滅の暗い側なら暗くする
    /// - 消えたセグメントは「減った部分の枠を残す」が ON なら薄く出す
    static func segmentOpacity(isLit: Bool, opacity: Double, showsDepleted: Bool, phase: SegmentPhase) -> Double {
        switch phase {
        case .finished(let flashOn):
            return flashOn ? opacity : 0
        case .normal(let dimmed):
            if isLit { return dimmed ? opacity * IndicatorEffects.blinkDimFactor : opacity }
            return showsDepleted ? depletedOpacity : 0
        }
    }

    /// リングのサイズ S / M / L の直径（SPEC 3.4）。
    static func diameter(forSize size: String) -> CGFloat {
        switch size {
        case "S": 80
        case "L": 160
        default: 120
        }
    }
}

extension Color {
    init(hsl: HSL) {
        let rgb = hsl.rgb
        self.init(.sRGB, red: rgb.red, green: rgb.green, blue: rgb.blue)
    }
}
