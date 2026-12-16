import Foundation
import Testing

@testable import ColorTimer

@Suite("TimeText")
struct TimeTextTests {
    @Test(
        "1分以上は m:ss、1分未満は秒のみ。端数は切り上げ",
        arguments: [
            (600.0, "10:00"),
            (599.1, "10:00"),
            (599.0, "9:59"),
            (61.0, "1:01"),
            (60.0, "1:00"),
            (59.5, "1:00"),
            (59.0, "59"),
            (9.0, "9"),
            (0.2, "1"),
            (0.0, "0"),
            (-3.0, "0"),
            (3600.0, "60:00"),
        ]
    )
    func format(remaining: TimeInterval, expected: String) {
        #expect(TimeText.format(remaining) == expected)
    }
}
