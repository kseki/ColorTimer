import Foundation
import Testing

@testable import ColorTimer

@Suite("SettingsRange")
struct SettingsRangeTests {
    @Test("色の段階数は 4〜12 に丸める")
    func colorSteps() {
        #expect(SettingsRange.colorSteps(2) == 4)
        #expect(SettingsRange.colorSteps(10) == 10)
        #expect(SettingsRange.colorSteps(20) == 12)
    }

    @Test("不透明度は 30〜100% に丸める")
    func opacity() {
        #expect(SettingsRange.opacity(0.1) == 0.3)
        #expect(SettingsRange.opacity(0.85) == 0.85)
        #expect(SettingsRange.opacity(1.5) == 1.0)
    }

    @Test("赤ゾーンの割合は 5〜25% に丸める")
    func redZone() {
        #expect(SettingsRange.redZoneRatio(0) == 0.05)
        #expect(SettingsRange.redZoneRatio(0.1) == 0.1)
        #expect(SettingsRange.redZoneRatio(0.5) == 0.25)
    }

    @Test("最大時間とリングサイズは選択肢以外を既定値にする")
    func choices() {
        #expect(SettingsRange.maxDuration(90) == 90)
        #expect(SettingsRange.maxDuration(45) == 60)
        #expect(SettingsRange.ringSize("L") == "L")
        #expect(SettingsRange.ringSize("XL") == "M")
    }
}

@Suite("PresetList")
struct PresetListTests {
    @Test("既定値は 5 / 10 / 15 / 25 / 30 / 60")
    func defaults() {
        #expect(PresetList.default.minutes == [5, 10, 15, 25, 30, 60])
        #expect(PresetList.default.rawValue == "5,10,15,25,30,60")
    }

    @Test("文字列から読み込み、往復で一致する")
    func roundTrip() throws {
        let list = try #require(PresetList(rawValue: "3, 7,45"))
        #expect(list.minutes == [3, 7, 45])
        #expect(PresetList(rawValue: list.rawValue) == list)
    }

    @Test("壊れた値や空は読み込まない", arguments: ["", ",,", "abc"])
    func invalidRaw(raw: String) {
        #expect(PresetList(rawValue: raw) == nil)
    }

    @Test("範囲外は丸め、重複は除き、小さい順に並べ、最大 6 個")
    func normalizes() {
        let list = PresetList([200, 0, 10, 10, 5, 1, 2, 3, 4])
        #expect(list.minutes == [1, 2, 3, 4, 5, 10])
    }

    @Test("6 個あるときは追加できない")
    func addLimit() {
        var list = PresetList.default
        #expect(!list.canAdd)
        list.add(45)
        #expect(list.minutes == PresetList.default.minutes)
    }

    @Test("追加すると並べ替えられる")
    func addSorts() {
        var list = PresetList([10, 30])
        list.add(20)
        #expect(list.minutes == [10, 20, 30])
    }

    @Test("最後の 1 つは削除できない")
    func removeKeepsOne() {
        var list = PresetList([10, 20])
        list.remove(at: 0)
        #expect(list.minutes == [20])
        #expect(!list.canRemove)
        list.remove(at: 0)
        #expect(list.minutes == [20])
    }

    @Test("値を変えると並べ替えられ、範囲外は丸める")
    func setValue() {
        var list = PresetList([10, 20, 30])
        list.set(50, at: 0)
        #expect(list.minutes == [20, 30, 50])
        list.set(999, at: 2)
        #expect(list.minutes == [20, 30, 120])
        list.set(5, at: 9)
        #expect(list.minutes == [20, 30, 120])
    }
}
