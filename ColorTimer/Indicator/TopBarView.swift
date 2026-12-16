import SwiftUI

/// 画面上端の細い横バー（SPEC 4.2 / 5.4）。左端が赤で、右側から消えていく。
struct TopBarView: View {
    let model: IndicatorModel

    @AppStorage(SettingsKey.colorSteps) private var colorSteps = SettingsDefault.colorSteps
    @AppStorage(SettingsKey.redZoneRatio) private var redZoneRatio = SettingsDefault.redZoneRatio
    @AppStorage(SettingsKey.opacity) private var opacity = SettingsDefault.opacity
    @AppStorage(SettingsKey.showDepletedOutline) private var showDepletedOutline = SettingsDefault.showDepletedOutline
    @AppStorage(SettingsKey.blinkInRedZone) private var blinkInRedZone = SettingsDefault.blinkInRedZone

    /// セグメント間のすき間（pt）。
    private let gap: CGFloat = 1

    var body: some View {
        let layout = SegmentLayout(colorSteps: colorSteps, redZoneRatio: redZoneRatio)
        let colors = Palette.colors(steps: layout.colorSteps).map(Color.init(hsl:))
        let litCount = layout.litCount(fractionRemaining: model.fractionRemaining)
        let isDimmed = blinkInRedZone && layout.isInRedZone(litCount: litCount) && model.isBlinkDimPhase

        HStack(spacing: gap) {
            ForEach(0..<layout.count, id: \.self) { index in
                colors[layout.colorIndices[index]]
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
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
