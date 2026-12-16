import Foundation
import Testing

@testable import ColorTimer

@Suite("StatusGauge")
struct StatusGaugeTests {
    @Test("満タンなら全セグメントが点灯し、左端は赤、右端は緑")
    func full() throws {
        let segments = StatusGauge.segments(fractionRemaining: 1, colorSteps: 10, redZoneRatio: 0.1)
        #expect(segments.count == 60)
        #expect(segments.allSatisfy { $0.isLit })
        let first = try #require(segments.first)
        let last = try #require(segments.last)
        #expect(first.color == Palette.color(at: 1))
        #expect(last.color == Palette.color(at: 0))
    }

    @Test("右側から消えていく")
    func depletesFromRight() {
        let segments = StatusGauge.segments(fractionRemaining: 0.5, colorSteps: 10, redZoneRatio: 0.1)
        #expect(segments.prefix(30).allSatisfy { $0.isLit })
        #expect(!segments.suffix(30).contains { $0.isLit })
    }

    @Test("画像は 22×8pt")
    @MainActor
    func imageSize() {
        let segments = StatusGauge.segments(fractionRemaining: 0.3, colorSteps: 10, redZoneRatio: 0.1)
        let image = StatusGauge.image(segments: segments, dimmed: false)
        #expect(image.size == StatusGauge.size)
        #expect(!image.isTemplate)
    }
}
