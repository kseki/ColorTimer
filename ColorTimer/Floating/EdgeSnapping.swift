import CoreGraphics

/// 画面の端への吸着（SPEC 5.2）。
enum EdgeSnapping {
    /// 吸着する距離（pt）。
    static let threshold: CGFloat = 12

    /// frame の各辺が bounds の辺から threshold 以内なら、その辺にぴったり合わせた origin を返す。
    static func snappedOrigin(of frame: CGRect, to bounds: CGRect, threshold: CGFloat = threshold) -> CGPoint {
        var origin = frame.origin
        if abs(frame.minX - bounds.minX) <= threshold {
            origin.x = bounds.minX
        } else if abs(frame.maxX - bounds.maxX) <= threshold {
            origin.x = bounds.maxX - frame.width
        }
        if abs(frame.minY - bounds.minY) <= threshold {
            origin.y = bounds.minY
        } else if abs(frame.maxY - bounds.maxY) <= threshold {
            origin.y = bounds.maxY - frame.height
        }
        return origin
    }

    /// frame が bounds からはみ出さないよう origin を寄せる。復元時に画面外へ出ないようにする。
    static func clampedOrigin(of frame: CGRect, into bounds: CGRect) -> CGPoint {
        CGPoint(
            x: min(max(frame.minX, bounds.minX), max(bounds.minX, bounds.maxX - frame.width)),
            y: min(max(frame.minY, bounds.minY), max(bounds.minY, bounds.maxY - frame.height))
        )
    }
}
