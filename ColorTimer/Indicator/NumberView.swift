import SwiftUI

/// 残り時間の数字（SPEC 4.3）。白文字に黒の半透明の縁取り。赤ゾーンでは赤文字。
struct NumberView: View {
    let model: IndicatorModel

    @AppStorage(SettingsKey.colorSteps) private var colorSteps = SettingsDefault.colorSteps
    @AppStorage(SettingsKey.redZoneRatio) private var redZoneRatio = SettingsDefault.redZoneRatio
    @AppStorage(SettingsKey.opacity) private var opacity = SettingsDefault.opacity
    @AppStorage(SettingsKey.ringSize) private var ringSize = SettingsDefault.ringSize
    @AppStorage(SettingsKey.blinkInRedZone) private var blinkInRedZone = SettingsDefault.blinkInRedZone

    /// 縁取りの太さ（pt）と不透明度。
    private let outlineWidth: CGFloat = 1.5
    private let outlineOpacity = 0.6

    var body: some View {
        let layout = SegmentLayout(colorSteps: colorSteps, redZoneRatio: redZoneRatio)
        let isFinished = model.state == .finished
        let isRed =
            isFinished || layout.isInRedZone(litCount: layout.litCount(fractionRemaining: model.fractionRemaining))
        let isDimmed = blinkInRedZone && isRed && !isFinished && model.isBlinkDimPhase
        let visibleOpacity =
            isFinished
            ? (model.isFlashOn ? opacity : 0) : (isDimmed ? opacity * IndicatorEffects.blinkDimFactor : opacity)
        let red = Color(hsl: Palette.color(at: 1))
        let text = TimeText.format(model.remaining)
        let fontSize = Self.fontSize(forRingSize: ringSize)

        ZStack {
            ForEach(Self.outlineOffsets.indices, id: \.self) { index in
                let offset = Self.outlineOffsets[index]
                label(text, size: fontSize)
                    .foregroundStyle(.black.opacity(outlineOpacity))
                    .offset(x: offset.dx * outlineWidth, y: offset.dy * outlineWidth)
            }
            label(text, size: fontSize)
                .foregroundStyle(isRed ? red : .white)
                .animation(.easeInOut(duration: IndicatorStyle.fadeDuration), value: isRed)
        }
        .opacity(visibleOpacity)
        .animation(.easeInOut(duration: IndicatorStyle.effectFadeDuration), value: visibleOpacity)
        .fixedSize()
    }

    private func label(_ text: String, size: CGFloat) -> some View {
        Text(text)
            .font(.system(size: size, weight: .bold, design: .rounded).monospacedDigit())
    }

    static func fontSize(forRingSize size: String) -> CGFloat {
        (IndicatorStyle.diameter(forSize: size) * 0.2).rounded()
    }

    /// 縁取り用に文字をずらす 8 方向。
    private static let outlineOffsets: [CGVector] = [
        CGVector(dx: -1, dy: -1), CGVector(dx: 0, dy: -1), CGVector(dx: 1, dy: -1),
        CGVector(dx: -1, dy: 0), CGVector(dx: 1, dy: 0),
        CGVector(dx: -1, dy: 1), CGVector(dx: 0, dy: 1), CGVector(dx: 1, dy: 1),
    ]
}
