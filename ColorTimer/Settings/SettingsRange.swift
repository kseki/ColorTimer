import Foundation

/// 詳細設定の範囲と選択肢（SPEC 3.4）。値はここで丸めてから使う。
enum SettingsRange {
    static let colorSteps = 4...12
    static let opacity = 0.30...1.00
    static let redZoneRatio = 0.05...0.25
    static let maxDurationChoices = [30, 60, 90, 120]
    static let ringSizes = ["S", "M", "L"]
    static let maxPresetCount = 6

    static func colorSteps(_ value: Int) -> Int {
        value.clamped(to: colorSteps)
    }

    static func opacity(_ value: Double) -> Double {
        value.clamped(to: opacity)
    }

    static func redZoneRatio(_ value: Double) -> Double {
        value.clamped(to: redZoneRatio)
    }

    /// 選択肢にない値は既定値にする。
    static func maxDuration(_ value: Int) -> Int {
        maxDurationChoices.contains(value) ? value : SettingsDefault.maxDurationMinutes
    }

    static func ringSize(_ value: String) -> String {
        ringSizes.contains(value) ? value : SettingsDefault.ringSize
    }
}

/// プリセットの分のリスト。@AppStorage に「5,10,15」の形の文字列で保存する。
struct PresetList: Equatable, Sendable, RawRepresentable {
    /// 1 つのプリセットとして選べる範囲（分）。ドラッグバーの最大と同じ 120 分まで。
    static let allowedMinutes = 1...120

    private(set) var minutes: [Int]

    init(_ minutes: [Int]) {
        self.minutes = Self.normalize(minutes)
    }

    init?(rawValue: String) {
        let values = rawValue.split(separator: ",").compactMap { Int($0.trimmingCharacters(in: .whitespaces)) }
        let normalized = Self.normalize(values)
        guard !normalized.isEmpty else { return nil }
        minutes = normalized
    }

    var rawValue: String {
        minutes.map(String.init).joined(separator: ",")
    }

    static let `default` = PresetList(SettingsDefault.presetMinutes)

    var canAdd: Bool { minutes.count < SettingsRange.maxPresetCount }
    var canRemove: Bool { minutes.count > 1 }

    /// 末尾に追加する。上限に達していれば何もしない。
    mutating func add(_ value: Int) {
        guard canAdd else { return }
        minutes = Self.normalize(minutes + [value])
    }

    /// 指定位置を削除する。最後の 1 つは消さない。
    mutating func remove(at index: Int) {
        guard canRemove, minutes.indices.contains(index) else { return }
        minutes.remove(at: index)
    }

    /// 指定位置の値を変える。
    mutating func set(_ value: Int, at index: Int) {
        guard minutes.indices.contains(index) else { return }
        var copy = minutes
        copy[index] = value
        minutes = Self.normalize(copy)
    }

    /// 範囲内に丸め、重複を除いて小さい順に並べ、最大 6 個にする。
    private static func normalize(_ values: [Int]) -> [Int] {
        let clamped = values.map { $0.clamped(to: allowedMinutes) }
        return Array(Set(clamped).sorted().prefix(SettingsRange.maxPresetCount))
    }
}
