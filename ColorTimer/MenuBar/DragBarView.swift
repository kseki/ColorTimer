import SwiftUI

/// 押したまま横にドラッグして時間を決めるバー（SPEC 3.2）。
///
/// ドラッグ中は選んだ時間ぶんを色分けでプレビューし、離すとスタートする。
/// Esc、またはバーの外で離した場合はキャンセル。
struct DragBarView: View {
    let maxMinutes: Int
    let colorSteps: Int
    let redZoneRatio: Double
    let escapeSignal: EscapeSignal
    let onDragChange: (DragBarSession?) -> Void
    let onFinish: (Int) -> Void

    static let width: CGFloat = 260
    static let height: CGFloat = 28

    @State private var session: DragBarSession?

    var body: some View {
        let mapping = DragBarMapping(width: Self.width, maxMinutes: maxMinutes)
        ZStack(alignment: .leading) {
            RoundedRectangle(cornerRadius: 6)
                .fill(Color.primary.opacity(0.08))
            RoundedRectangle(cornerRadius: 6)
                .strokeBorder(Color.primary.opacity(0.15))
            if let session {
                preview(width: mapping.x(forMinutes: session.minutes))
                    .opacity(session.isInside && !session.isCancelled ? 1 : 0.3)
            }
            ticks(mapping: mapping)
        }
        .frame(width: Self.width, height: Self.height)
        .contentShape(Rectangle())
        .gesture(dragGesture(mapping: mapping))
        .onChange(of: escapeSignal.count) {
            guard session != nil else { return }
            session?.cancel()
            onDragChange(session)
        }
    }

    /// 選んだ時間ぶんのプレビュー。開始時のインジケーターと同じく、左端が赤で右へ緑になる。
    private func preview(width: CGFloat) -> some View {
        let layout = SegmentLayout(colorSteps: colorSteps, redZoneRatio: redZoneRatio)
        let colors = Palette.colors(steps: layout.colorSteps).map(Color.init(hsl:))
        let visible = max(4, width)
        return HStack(spacing: 1) {
            ForEach(0..<layout.count, id: \.self) { index in
                colors[layout.colorIndices[index]]
            }
        }
        .frame(width: visible, height: Self.height)
        .clipShape(RoundedRectangle(cornerRadius: 6))
    }

    /// 15分ごとの目盛り。
    private func ticks(mapping: DragBarMapping) -> some View {
        let marks = stride(from: 15, to: maxMinutes, by: 15).map { $0 }
        return ZStack(alignment: .leading) {
            ForEach(marks, id: \.self) { minutes in
                Rectangle()
                    .fill(Color.primary.opacity(0.2))
                    .frame(width: 1, height: 6)
                    .offset(x: mapping.x(forMinutes: minutes), y: Self.height / 2 - 3)
            }
        }
        .allowsHitTesting(false)
    }

    private func dragGesture(mapping: DragBarMapping) -> some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .local)
            .onChanged { value in
                if session == nil {
                    session = DragBarSession(mapping: mapping, height: Self.height, startX: value.startLocation.x)
                }
                session?.move(toX: value.location.x, y: value.location.y)
                onDragChange(session)
            }
            .onEnded { value in
                let outcome = session?.release(atX: value.location.x, y: value.location.y) ?? .cancel
                session = nil
                onDragChange(nil)
                if case .start(let minutes) = outcome {
                    onFinish(minutes)
                }
            }
    }
}
