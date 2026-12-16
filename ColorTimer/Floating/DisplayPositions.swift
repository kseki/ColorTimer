import CoreGraphics
import Foundation

/// 位置の復元に使うディスプレイの情報。
struct DisplayInfo: Equatable, Sendable {
    let id: UInt32
    /// 画面全体の範囲（グローバル座標）。
    let frame: CGRect
    /// メニューバーと Dock を除いた範囲（グローバル座標）。
    let visibleFrame: CGRect
    let isMain: Bool
}

/// ディスプレイごとのウィンドウ位置（SPEC 5.2 / 7）。UserDefaults に JSON で保存する。
///
/// 位置はディスプレイの左下からの相対値で持つ。ディスプレイの並びを変えても同じ場所に戻る。
struct DisplayPositions: Codable, Equatable, Sendable {
    /// 最後に置いたディスプレイ。
    private(set) var lastDisplayID: UInt32?
    /// ディスプレイ ID（文字列）→ そのディスプレイの左下からの位置。
    private(set) var offsets: [String: CGPoint] = [:]

    /// 置いた位置を記録する。
    mutating func record(origin: CGPoint, on display: DisplayInfo) {
        offsets[String(display.id)] = CGPoint(x: origin.x - display.frame.minX, y: origin.y - display.frame.minY)
        lastDisplayID = display.id
    }

    /// 復元する位置（グローバル座標）と、そのディスプレイ。
    ///
    /// 最後に置いたディスプレイがあればそこ、なければ位置を保存してある別のディスプレイ（メイン画面を優先）。
    /// どれもなければ nil（呼び出し側でメイン画面の右上付近に置く）。
    func restore(on displays: [DisplayInfo]) -> (origin: CGPoint, display: DisplayInfo)? {
        let candidates =
            displays.filter { $0.id == lastDisplayID }
            + displays.filter { $0.isMain && $0.id != lastDisplayID }
            + displays.filter { !$0.isMain && $0.id != lastDisplayID }
        for display in candidates {
            if let offset = offsets[String(display.id)] {
                return (CGPoint(x: display.frame.minX + offset.x, y: display.frame.minY + offset.y), display)
            }
        }
        return nil
    }

    init() {}

    init?(json: String?) {
        guard let data = json?.data(using: .utf8),
            let decoded = try? JSONDecoder().decode(Self.self, from: data)
        else { return nil }
        self = decoded
    }

    var json: String {
        guard let data = try? JSONEncoder().encode(self), let text = String(bytes: data, encoding: .utf8) else {
            return "{}"
        }
        return text
    }
}
