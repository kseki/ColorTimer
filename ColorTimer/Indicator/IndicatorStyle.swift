import SwiftUI

/// インジケーターの見た目に関する定数。
enum IndicatorStyle {
    /// 消えたセグメントを残すときの不透明度（SPEC 4.2）。
    static let depletedOpacity = 0.15
    /// 色の切り替わりのフェード時間（SPEC 4.2）。
    static let fadeDuration = 0.25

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
