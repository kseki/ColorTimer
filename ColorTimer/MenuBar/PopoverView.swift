import SwiftUI

/// 左クリックで開く設定パネルの中身（SPEC 3.2）。
struct PopoverView: View {
    let model: IndicatorModel
    let escapeSignal: EscapeSignal
    let onStart: (Int) -> Void
    /// ドラッグバーを離したとき。キャンセル済みかの最終判定は呼び出し側で行う。
    let onDragFinish: (Int) -> Void
    let onTogglePause: () -> Void
    let onStop: () -> Void
    let onDraggingChange: (Bool) -> Void

    @AppStorage(SettingsKey.maxDurationMinutes) private var maxMinutes = SettingsDefault.maxDurationMinutes
    @AppStorage(SettingsKey.colorSteps) private var colorSteps = SettingsDefault.colorSteps
    @AppStorage(SettingsKey.redZoneRatio) private var redZoneRatio = SettingsDefault.redZoneRatio

    @State private var dragSession: DragBarSession?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if model.state == .running || model.state == .paused {
                runningControls
                Divider()
            }
            VStack(alignment: .leading, spacing: 6) {
                Text(dragLabel)
                    .font(.system(.headline, design: .rounded).monospacedDigit())
                    .foregroundStyle(dragLabelColor)
                DragBarView(
                    maxMinutes: maxMinutes,
                    colorSteps: colorSteps,
                    redZoneRatio: redZoneRatio,
                    escapeSignal: escapeSignal,
                    onDragChange: { session in
                        dragSession = session
                        onDraggingChange(session != nil)
                    },
                    onFinish: onDragFinish
                )
                HStack {
                    Text("1分")
                    Spacer()
                    Text("\(maxMinutes)分")
                }
                .font(.caption2)
                .foregroundStyle(.secondary)
            }
            presets
        }
        .padding(16)
        .frame(width: DragBarView.width + 32)
    }

    private var dragLabel: String {
        guard let dragSession else {
            return model.state == .idle ? "ドラッグして時間を決める" : "ドラッグで時間を設定し直す"
        }
        if dragSession.isCancelled { return "キャンセル" }
        if !dragSession.isInside { return "離すとキャンセル" }
        return "\(dragSession.minutes)分"
    }

    private var dragLabelColor: Color {
        guard let dragSession, dragSession.isInside, !dragSession.isCancelled else { return .secondary }
        return .primary
    }

    private var runningControls: some View {
        HStack {
            Text(TimeText.format(model.remaining))
                .font(.system(.title2, design: .rounded).monospacedDigit().bold())
            if model.state == .paused {
                Text("一時停止中").font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            Button(model.state == .running ? "一時停止" : "再開", action: onTogglePause)
            Button("停止", role: .destructive, action: onStop)
        }
    }

    private var presets: some View {
        let minutes =
            UserDefaults.standard.array(forKey: SettingsKey.presetMinutes) as? [Int] ?? SettingsDefault.presetMinutes
        return HStack(spacing: 4) {
            ForEach(Array(minutes.prefix(6).enumerated()), id: \.offset) { _, value in
                Button {
                    onStart(value)
                } label: {
                    Text("\(value)分")
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .frame(maxWidth: .infinity)
                }
            }
        }
        .buttonStyle(.bordered)
    }
}
