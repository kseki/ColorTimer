import Foundation
import Testing

@testable import ColorTimer

@Suite("Palette")
struct PaletteTests {
    @Test("段階数ぶんの色を返す", arguments: [4, 10, 12])
    func count(steps: Int) {
        #expect(Palette.colors(steps: steps).count == steps)
    }

    @Test("先頭は緑（135°・62%・44%）、末尾は赤（0°・80%・44%）")
    func endpoints() throws {
        let colors = Palette.colors(steps: 10)
        let first = try #require(colors.first)
        let last = try #require(colors.last)
        #expect(first.hue == 135)
        #expect(abs(first.saturation - 0.62) < 1e-9)
        #expect(abs(first.lightness - 0.44) < 1e-9)
        #expect(last.hue == 0)
        #expect(abs(last.saturation - 0.80) < 1e-9)
        #expect(abs(last.lightness - 0.44) < 1e-9)
    }

    @Test("色相は単調に減り、中間は明るい")
    func monotonicHueAndBrightMiddle() {
        let colors = Palette.colors(steps: 11)
        for (previous, next) in zip(colors, colors.dropFirst()) {
            #expect(next.hue < previous.hue)
            #expect(next.saturation > previous.saturation)
        }
        #expect(abs(colors[5].lightness - 0.52) < 1e-9)
    }

    @Test(
        "HSL から RGB への変換",
        arguments: [
            (HSL(hue: 0, saturation: 1, lightness: 0.5), RGB(red: 1, green: 0, blue: 0)),
            (HSL(hue: 120, saturation: 1, lightness: 0.5), RGB(red: 0, green: 1, blue: 0)),
            (HSL(hue: 240, saturation: 1, lightness: 0.5), RGB(red: 0, green: 0, blue: 1)),
            (HSL(hue: 60, saturation: 1, lightness: 0.5), RGB(red: 1, green: 1, blue: 0)),
            (HSL(hue: 0, saturation: 0, lightness: 1), RGB(red: 1, green: 1, blue: 1)),
            (HSL(hue: 200, saturation: 0, lightness: 0), RGB(red: 0, green: 0, blue: 0)),
            (HSL(hue: 360, saturation: 1, lightness: 0.25), RGB(red: 0.5, green: 0, blue: 0)),
        ]
    )
    func hslToRGB(hsl: HSL, expected: RGB) {
        let rgb = hsl.rgb
        #expect(abs(rgb.red - expected.red) < 1e-9)
        #expect(abs(rgb.green - expected.green) < 1e-9)
        #expect(abs(rgb.blue - expected.blue) < 1e-9)
    }
}
