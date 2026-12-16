import Foundation
import Testing

@testable import ColorTimer

/// テスト環境そのものが動くことを確かめるテスト。実装が入ったら消してよい。
@Suite("テスト環境")
struct SetupTests {
    @Test("アプリのモジュールを読み込める")
    func appModuleLoads() {
        #expect(Bundle(for: AppDelegate.self).bundleIdentifier == "com.kseki.ColorTimer")
    }

    @Test("FixedClock で時刻を進められる")
    func fixedClockAdvances() {
        let clock = FixedClock()
        let start = clock.now()
        clock.advance(by: 90)
        #expect(clock.now().timeIntervalSince(start) == 90)
    }

    @Test("パラメータ化テストが動く", arguments: [1, 5, 60])
    func parameterized(minutes: Int) {
        #expect(minutes > 0)
    }
}
