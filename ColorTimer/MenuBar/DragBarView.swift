import SwiftUI

/// 押したまま横にドラッグして時間を決めるバー（SPEC 3.2）。
///
/// ドラッグ中は選んだ時間ぶんを色分けでプレビューし、離すとスタートする。
/// Esc、またはバーの外で離した場合はキャンセル。
struct DragBarView: View {
    let maxMinutes: Int
    let colorSteps: Int
    let redZoneRatio: Double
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
        .overlay(tracking(mapping: mapping))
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

    private func tracking(mapping: DragBarMapping) -> some View {
        DragTrackingRepresentable(
            onBegin: { point in
                session = DragBarSession(mapping: mapping, height: Self.height, startX: point.x)
                session?.move(toX: point.x, y: point.y)
                onDragChange(session)
            },
            onMove: { point in
                session?.move(toX: point.x, y: point.y)
                onDragChange(session)
            },
            onEscape: {
                Log.app.info("ドラッグを Esc でキャンセル")
                session?.cancel()
                onDragChange(session)
            },
            onEnd: { point in
                let outcome = session?.release(atX: point.x, y: point.y) ?? .cancel
                session = nil
                onDragChange(nil)
                if case .start(let minutes) = outcome {
                    onFinish(minutes)
                }
            }
        )
    }
}
