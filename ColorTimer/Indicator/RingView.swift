import SwiftUI

/// 色分けされた円形インジケーター（SPEC 4.2）。
///
/// 12時の位置を起点に時計回りにセグメントを並べる。12時の直後が赤で、最後まで残る。
/// 緑側（12時の直前、反時計回りの端）から消えていく。
struct RingView: View {
    let model: IndicatorModel

    @AppStorage(SettingsKey.colorSteps) private var colorSteps = SettingsDefault.colorSteps
    @AppStorage(SettingsKey.redZoneRatio) private var redZoneRatio = SettingsDefault.redZoneRatio
    @AppStorage(SettingsKey.opacity) private var opacity = SettingsDefault.opacity
    @AppStorage(SettingsKey.showDepletedOutline) private var showDepletedOutline = SettingsDefault.showDepletedOutline
    @AppStorage(SettingsKey.ringSize) private var ringSize = SettingsDefault.ringSize
    @AppStorage(SettingsKey.blinkInRedZone) private var blinkInRedZone = SettingsDefault.blinkInRedZone

    /// セグメント間のすき間（度）。
    private let gapDegrees = 1.2

    var body: some View {
        let layout = SegmentLayout(colorSteps: colorSteps, redZoneRatio: redZoneRatio)
        let colors = Palette.colors(steps: layout.colorSteps).map(Color.init(hsl:))
        let litCount = layout.litCount(fractionRemaining: model.fractionRemaining)
        let diameter = IndicatorStyle.diameter(forSize: ringSize)
        let lineWidth = diameter * 0.14
        let isDimmed = blinkInRedZone && layout.isInRedZone(litCount: litCount) && model.isBlinkDimPhase

        ZStack {
            ForEach(0..<layout.count, id: \.self) { index in
                RingSegment(index: index, count: layout.count, gapDegrees: gapDegrees)
                    .stroke(
                        colors[layout.colorIndices[index]], style: StrokeStyle(lineWidth: lineWidth, lineCap: .butt)
                    )
                    .opacity(
                        IndicatorStyle.segmentOpacity(
                            isLit: index < litCount,
                            opacity: opacity,
                            showsDepleted: showDepletedOutline,
                            phase: .init(model: model, isDimmed: isDimmed)
                        )
                    )
                    .animation(.easeInOut(duration: IndicatorStyle.fadeDuration), value: litCount)
                    .animation(.easeInOut(duration: IndicatorStyle.effectFadeDuration), value: isDimmed)
                    .animation(.easeInOut(duration: IndicatorStyle.effectFadeDuration), value: model.isFlashOn)
            }
        }
        .padding(lineWidth / 2)
        .frame(width: diameter, height: diameter)
    }
}

/// リングの 1 セグメントの弧。
struct RingSegment: Shape {
    let index: Int
    let count: Int
    let gapDegrees: Double

    func path(in rect: CGRect) -> Path {
        let span = 360.0 / Double(count)
        // SwiftUI の角度は 3時が 0°で、y 軸が下向きなので値が増えると時計回りに見える。
        let start = -90.0 + span * Double(index) + gapDegrees / 2
        let end = start + span - gapDegrees
        var path = Path()
        path.addArc(
            center: CGPoint(x: rect.midX, y: rect.midY),
            radius: min(rect.width, rect.height) / 2,
            startAngle: .degrees(start),
            endAngle: .degrees(end),
            clockwise: false
        )
        return path
    }
}
