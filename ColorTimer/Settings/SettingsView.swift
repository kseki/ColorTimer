import SwiftUI

/// 詳細設定ウィンドウの中身（SPEC 3.4）。変更は即座に保存・反映される。
struct SettingsView: View {
    @AppStorage(SettingsKey.colorSteps) private var colorSteps = SettingsDefault.colorSteps
    @AppStorage(SettingsKey.opacity) private var opacity = SettingsDefault.opacity
    @AppStorage(SettingsKey.redZoneRatio) private var redZoneRatio = SettingsDefault.redZoneRatio
    @AppStorage(SettingsKey.maxDurationMinutes) private var maxMinutes = SettingsDefault.maxDurationMinutes
    @AppStorage(SettingsKey.presetMinutes) private var presets = SettingsDefault.presets
    @AppStorage(SettingsKey.ringSize) private var ringSize = SettingsDefault.ringSize

    @State private var newPreset = 20

    var body: some View {
        Form {
            Section("インジケーター") {
                Picker("リングのサイズ", selection: $ringSize) {
                    Text("S（80pt）").tag("S")
                    Text("M（120pt）").tag("M")
                    Text("L（160pt）").tag("L")
                }
                .pickerStyle(.segmented)

                LabeledContent("不透明度") {
                    HStack {
                        Slider(value: $opacity, in: SettingsRange.opacity, step: 0.05)
                        Text("\(Int((opacity * 100).rounded()))%")
                            .monospacedDigit()
                            .frame(width: 44, alignment: .trailing)
                    }
                }

                Stepper(value: $colorSteps, in: SettingsRange.colorSteps) {
                    LabeledContent("色の段階数") {
                        Text("\(colorSteps)").monospacedDigit()
                    }
                }

                LabeledContent("赤ゾーンの割合") {
                    HStack {
                        Slider(value: $redZoneRatio, in: SettingsRange.redZoneRatio, step: 0.01)
                        Text("\(Int((redZoneRatio * 100).rounded()))%")
                            .monospacedDigit()
                            .frame(width: 44, alignment: .trailing)
                    }
                }

                PalettePreview(colorSteps: colorSteps, redZoneRatio: redZoneRatio)
            }

            Section("時間") {
                Picker("ドラッグバーの最大時間", selection: $maxMinutes) {
                    ForEach(SettingsRange.maxDurationChoices, id: \.self) { value in
                        Text("\(value)分").tag(value)
                    }
                }
                .pickerStyle(.segmented)

                LabeledContent("プリセット（最大 \(SettingsRange.maxPresetCount) 個）") {
                    HStack(spacing: 6) {
                        ForEach(Array(presets.minutes.enumerated()), id: \.element) { index, value in
                            presetChip(value: value, index: index)
                        }
                    }
                }

                HStack {
                    Stepper(value: $newPreset, in: PresetList.allowedMinutes) {
                        Text("追加する時間：\(newPreset)分").monospacedDigit()
                    }
                    Spacer()
                    Button("追加") { presets.add(newPreset) }
                        .disabled(!presets.canAdd || presets.minutes.contains(newPreset))
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 520)
        .fixedSize(horizontal: false, vertical: true)
    }

    private func presetChip(value: Int, index: Int) -> some View {
        HStack(spacing: 2) {
            Text("\(value)分").monospacedDigit()
            Button {
                presets.remove(at: index)
            } label: {
                Image(systemName: "xmark.circle.fill")
            }
            .buttonStyle(.plain)
            .foregroundStyle(.secondary)
            .disabled(!presets.canRemove)
            .help("このプリセットを削除")
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 2)
        .background(Capsule().fill(Color.primary.opacity(0.08)))
    }
}

/// 色の段階と赤ゾーンを確認するための横長のプレビュー。左端が赤。
private struct PalettePreview: View {
    let colorSteps: Int
    let redZoneRatio: Double

    var body: some View {
        let layout = SegmentLayout(colorSteps: colorSteps, redZoneRatio: redZoneRatio)
        let colors = Palette.colors(steps: layout.colorSteps).map(Color.init(hsl:))
        HStack(spacing: 1) {
            ForEach(0..<layout.count, id: \.self) { index in
                colors[layout.colorIndices[index]]
            }
        }
        .frame(height: 12)
        .clipShape(RoundedRectangle(cornerRadius: 3))
    }
}
