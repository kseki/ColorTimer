import AppKit

/// メニューバーに出す小さな横ゲージ（SPEC 3.1）。インジケーターと同じ色分けで残量を表す。
///
/// 左端が赤で、右側から減っていく（上端バーと同じ向き）。
enum StatusGauge {
    static let size = NSSize(width: 22, height: 8)

    /// ゲージに描く 1 本ぶんの情報。左から順に並ぶ。
    struct Segment: Equatable {
        let color: HSL
        let isLit: Bool
    }

    /// 描画の元になるセグメントの並び。テストできるよう画像と分けている。
    static func segments(fractionRemaining: Double, colorSteps: Int, redZoneRatio: Double) -> [Segment] {
        let layout = SegmentLayout(colorSteps: colorSteps, redZoneRatio: redZoneRatio)
        let colors = Palette.colors(steps: layout.colorSteps)
        let litCount = layout.litCount(fractionRemaining: fractionRemaining)
        return (0..<layout.count).map { index in
            Segment(color: colors[layout.colorIndices[index]], isLit: index < litCount)
        }
    }

    /// ゲージの画像。dimmed なら全体を薄くする（一時停止中）。
    static func image(segments: [Segment], dimmed: Bool) -> NSImage {
        let image = NSImage(size: size, flipped: false) { rect in
            let alpha: CGFloat = dimmed ? 0.45 : 1
            let inner = rect.insetBy(dx: 1, dy: 1)
            let border = NSBezierPath(roundedRect: rect.insetBy(dx: 0.5, dy: 0.5), xRadius: 2, yRadius: 2)
            NSColor.labelColor.withAlphaComponent(0.12 * alpha).setFill()
            border.fill()

            NSGraphicsContext.saveGraphicsState()
            NSBezierPath(roundedRect: inner, xRadius: 1.5, yRadius: 1.5).addClip()
            let width = inner.width / CGFloat(max(1, segments.count))
            for (index, segment) in segments.enumerated() where segment.isLit {
                let rgb = segment.color.rgb
                NSColor(srgbRed: rgb.red, green: rgb.green, blue: rgb.blue, alpha: alpha).setFill()
                // 隣とすき間ができないよう少し重ねて塗る。
                NSRect(x: inner.minX + width * CGFloat(index), y: inner.minY, width: width + 0.3, height: inner.height)
                    .fill()
            }
            NSGraphicsContext.restoreGraphicsState()

            NSColor.labelColor.withAlphaComponent(0.5 * alpha).setStroke()
            border.lineWidth = 1
            border.stroke()
            return true
        }
        image.isTemplate = false
        image.accessibilityDescription = "残り時間"
        return image
    }
}
