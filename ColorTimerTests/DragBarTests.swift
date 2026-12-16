import Foundation
import Testing

@testable import ColorTimer

@Suite("DragBarMapping")
struct DragBarMappingTests {
    let mapping = DragBarMapping(width: 260, maxMinutes: 60)

    @Test("左端は 1分、右端は最大時間")
    func endpoints() {
        #expect(mapping.minutes(atX: 0) == 1)
        #expect(mapping.minutes(atX: 260) == 60)
    }

    @Test("バーの外側は端に丸める")
    func clampsOutside() {
        #expect(mapping.minutes(atX: -50) == 1)
        #expect(mapping.minutes(atX: 999) == 60)
    }

    @Test("1分刻みでスナップする", arguments: [0.0, 13.3, 100, 130, 200.7, 259])
    func snapsToWholeMinutes(x: Double) {
        let minutes = mapping.minutes(atX: x)
        #expect((1...60).contains(minutes))
        let snappedX = mapping.x(forMinutes: minutes)
        #expect(abs(snappedX - x) <= 260.0 / 59 / 2 + 1e-9)
    }

    @Test("最大時間の設定に従う", arguments: [30, 90, 120])
    func maxMinutes(maxMinutes: Int) {
        let mapping = DragBarMapping(width: 260, maxMinutes: maxMinutes)
        #expect(mapping.minutes(atX: 260) == maxMinutes)
        #expect(mapping.x(forMinutes: maxMinutes) == 260)
        #expect(mapping.x(forMinutes: 1) == 0)
    }

    @Test("x と分は往復で一致する")
    func roundTrip() {
        for minutes in 1...60 {
            #expect(mapping.minutes(atX: mapping.x(forMinutes: minutes)) == minutes)
        }
    }
}

@Suite("DragBarSession")
struct DragBarSessionTests {
    let mapping = DragBarMapping(width: 260, maxMinutes: 60)

    func makeSession(startX: Double = 0) -> DragBarSession {
        DragBarSession(mapping: mapping, height: 28, startX: startX)
    }

    @Test("バーの上で離すとその時間でスタート")
    func releaseInsideStarts() {
        var session = makeSession()
        session.move(toX: 130, y: 14)
        #expect(session.minutes == 31)
        #expect(session.release(atX: 130, y: 14) == .start(minutes: 31))
    }

    @Test("少しはみ出しただけならスタートする")
    func smallOvershootStillStarts() {
        let session = makeSession()
        #expect(session.release(atX: 265, y: 32) == .start(minutes: 60))
    }

    @Test("バーの外で離すとキャンセル", arguments: [(130.0, 60.0), (130, -30), (300, 14), (-40, 14)])
    func releaseOutsideCancels(x: Double, y: Double) {
        var session = makeSession()
        session.move(toX: x, y: y)
        #expect(!session.isInside)
        #expect(session.release(atX: x, y: y) == .cancel)
    }

    @Test("外に出ている間はプレビューの時間を変えず、戻ると再開する")
    func outsideKeepsLastMinutes() {
        var session = makeSession()
        session.move(toX: 130, y: 14)
        session.move(toX: 200, y: 80)
        #expect(session.minutes == 31)
        session.move(toX: 260, y: 14)
        #expect(session.isInside)
        #expect(session.minutes == 60)
    }

    @Test("Esc でキャンセルしたら、バーの上で離してもスタートしない")
    func escapeCancels() {
        var session = makeSession()
        session.move(toX: 130, y: 14)
        session.cancel()
        session.move(toX: 200, y: 14)
        #expect(session.isCancelled)
        #expect(session.minutes == 31)
        #expect(session.release(atX: 200, y: 14) == .cancel)
    }
}
