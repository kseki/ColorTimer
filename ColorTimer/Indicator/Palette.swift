import Foundation

/// HSL 色。h は度（0〜360）、s と l は 0〜1。
struct HSL: Equatable, Sendable {
    var hue: Double
    var saturation: Double
    var lightness: Double

    /// sRGB（各 0〜1）に変換する。
    var rgb: RGB {
        let chroma = (1 - abs(2 * lightness - 1)) * saturation
        let huePrime = (hue.truncatingRemainder(dividingBy: 360) + 360).truncatingRemainder(dividingBy: 360) / 60
        let second = chroma * (1 - abs(huePrime.truncatingRemainder(dividingBy: 2) - 1))
        let match = lightness - chroma / 2
        let base: RGB
        switch huePrime {
        case 0..<1: base = RGB(red: chroma, green: second, blue: 0)
        case 1..<2: base = RGB(red: second, green: chroma, blue: 0)
        case 2..<3: base = RGB(red: 0, green: chroma, blue: second)
        case 3..<4: base = RGB(red: 0, green: second, blue: chroma)
        case 4..<5: base = RGB(red: second, green: 0, blue: chroma)
        default: base = RGB(red: chroma, green: 0, blue: second)
        }
        return RGB(red: base.red + match, green: base.green + match, blue: base.blue + match)
    }
}

/// sRGB 色。各 0〜1。
struct RGB: Equatable, Sendable {
    var red: Double
    var green: Double
    var blue: Double
}

/// 色の段階の生成（SPEC 4.1）。
enum Palette {
    static let startHue = 135.0
    static let endHue = 0.0
    static let startSaturation = 0.62
    static let endSaturation = 0.80
    static let baseLightness = 0.44
    static let lightnessBoost = 0.08

    /// 緑（インデックス 0）から赤（インデックス steps − 1）までの色を返す。
    /// 色相は 135° → 0° に線形、彩度は 62% → 80%、明度は 44% + 8%×sin(πt)。
    static func colors(steps: Int) -> [HSL] {
        guard steps > 1 else { return [color(at: 1)] }
        return (0..<steps).map { color(at: Double($0) / Double(steps - 1)) }
    }

    /// t = 0 が緑、t = 1 が赤。
    static func color(at progress: Double) -> HSL {
        let clamped = min(1, max(0, progress))
        return HSL(
            hue: startHue + (endHue - startHue) * clamped,
            saturation: startSaturation + (endSaturation - startSaturation) * clamped,
            lightness: baseLightness + lightnessBoost * sin(Double.pi * clamped)
        )
    }
}
