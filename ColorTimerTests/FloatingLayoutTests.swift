import CoreGraphics
import Foundation
import Testing

@testable import ColorTimer

@Suite("EdgeSnapping")
struct EdgeSnappingTests {
    let screen = CGRect(x: 0, y: 0, width: 1000, height: 800)

    @Test("端から 12pt 以内なら吸着する")
    func snapsWithinThreshold() {
        let frame = CGRect(x: 10, y: 790 - 100 + 8, width: 100, height: 100)
        #expect(EdgeSnapping.snappedOrigin(of: frame, to: screen) == CGPoint(x: 0, y: 700))
    }

    @Test("右端と下端にも吸着する")
    func snapsRightAndBottom() {
        let frame = CGRect(x: 1000 - 100 - 12, y: 12, width: 100, height: 100)
        #expect(EdgeSnapping.snappedOrigin(of: frame, to: screen) == CGPoint(x: 900, y: 0))
    }

    @Test("12pt より離れていれば動かさない")
    func noSnapOutsideThreshold() {
        let frame = CGRect(x: 13, y: 400, width: 100, height: 100)
        #expect(EdgeSnapping.snappedOrigin(of: frame, to: screen) == frame.origin)
    }

    @Test("画面の外に少しはみ出していても吸着する")
    func snapsFromOutside() {
        let frame = CGRect(x: -10, y: 400, width: 100, height: 100)
        #expect(EdgeSnapping.snappedOrigin(of: frame, to: screen).x == 0)
    }

    @Test("ずれた位置の画面でも吸着する")
    func offsetScreen() {
        let secondary = CGRect(x: 1000, y: -200, width: 800, height: 600)
        let frame = CGRect(x: 1005, y: -195, width: 50, height: 50)
        #expect(EdgeSnapping.snappedOrigin(of: frame, to: secondary) == CGPoint(x: 1000, y: -200))
    }

    @Test("画面外の位置は画面内に寄せる")
    func clamps() {
        let frame = CGRect(x: 2000, y: -50, width: 100, height: 100)
        #expect(EdgeSnapping.clampedOrigin(of: frame, into: screen) == CGPoint(x: 900, y: 0))
        let inside = CGRect(x: 300, y: 300, width: 100, height: 100)
        #expect(EdgeSnapping.clampedOrigin(of: inside, into: screen) == inside.origin)
    }
}

@Suite("DisplayPositions")
struct DisplayPositionsTests {
    let main = DisplayInfo(
        id: 1,
        frame: CGRect(x: 0, y: 0, width: 1440, height: 900),
        visibleFrame: CGRect(x: 0, y: 0, width: 1440, height: 875),
        isMain: true
    )
    let external = DisplayInfo(
        id: 2,
        frame: CGRect(x: 1440, y: 0, width: 2560, height: 1440),
        visibleFrame: CGRect(x: 1440, y: 0, width: 2560, height: 1415),
        isMain: false
    )

    @Test("何も保存していなければ nil")
    func emptyRestoresNothing() {
        #expect(DisplayPositions().restore(on: [main, external]) == nil)
    }

    @Test("最後に置いたディスプレイの位置を復元する")
    func restoresLastDisplay() throws {
        var positions = DisplayPositions()
        positions.record(origin: CGPoint(x: 100, y: 200), on: main)
        positions.record(origin: CGPoint(x: 2000, y: 300), on: external)
        let restored = try #require(positions.restore(on: [main, external]))
        #expect(restored.display == external)
        #expect(restored.origin == CGPoint(x: 2000, y: 300))
    }

    @Test("最後のディスプレイがなければ、保存のあるメイン画面に戻す")
    func fallsBackToSavedMain() throws {
        var positions = DisplayPositions()
        positions.record(origin: CGPoint(x: 100, y: 200), on: main)
        positions.record(origin: CGPoint(x: 2000, y: 300), on: external)
        let restored = try #require(positions.restore(on: [main]))
        #expect(restored.display == main)
        #expect(restored.origin == CGPoint(x: 100, y: 200))
    }

    @Test("どのディスプレイにも保存がなければ nil")
    func unknownDisplays() {
        var positions = DisplayPositions()
        positions.record(origin: CGPoint(x: 2000, y: 300), on: external)
        #expect(positions.restore(on: [main]) == nil)
    }

    @Test("ディスプレイの並びが変わっても、そのディスプレイ上の同じ場所に戻る")
    func relativeToDisplay() throws {
        var positions = DisplayPositions()
        positions.record(origin: CGPoint(x: 2000, y: 300), on: external)
        let moved = DisplayInfo(
            id: 2,
            frame: CGRect(x: -2560, y: 100, width: 2560, height: 1440),
            visibleFrame: CGRect(x: -2560, y: 100, width: 2560, height: 1415),
            isMain: false
        )
        let restored = try #require(positions.restore(on: [main, moved]))
        #expect(restored.origin == CGPoint(x: -2560 + 560, y: 100 + 300))
    }

    @Test("JSON で往復できる。壊れた値は読み込まない")
    func json() throws {
        var positions = DisplayPositions()
        positions.record(origin: CGPoint(x: 10, y: 20), on: main)
        let decoded = try #require(DisplayPositions(json: positions.json))
        #expect(decoded == positions)
        #expect(DisplayPositions(json: "not json") == nil)
        #expect(DisplayPositions(json: nil) == nil)
    }
}
