import AppKit

/// クリックしてもメニューが閉じないトグル項目（SPEC 3.3）。
///
/// NSMenuItem に view を設定すると、クリックしてもメニューは閉じない。
/// 見た目は標準の項目に合わせ、チェックマークとホバー時のハイライトを自前で描く。
final class ToggleMenuItemView: NSView {
    private let title: String
    private let key: String
    private let fallback: Bool
    private let defaults: UserDefaults
    private var isHovered = false

    private static let height: CGFloat = 22
    private static let checkColumn: CGFloat = 22
    private static let horizontalInset: CGFloat = 5

    init(title: String, key: String, fallback: Bool, defaults: UserDefaults = .standard) {
        self.title = title
        self.key = key
        self.fallback = fallback
        self.defaults = defaults
        let width = Self.width(for: title)
        super.init(frame: NSRect(x: 0, y: 0, width: width, height: Self.height))
        autoresizingMask = [.width]
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    var isOn: Bool {
        defaults.object(forKey: key) as? Bool ?? fallback
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackingAreas.forEach(removeTrackingArea)
        addTrackingArea(
            NSTrackingArea(
                rect: bounds,
                options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
                owner: self
            )
        )
    }

    override func mouseEntered(with _: NSEvent) {
        isHovered = true
        needsDisplay = true
    }

    override func mouseExited(with _: NSEvent) {
        isHovered = false
        needsDisplay = true
    }

    override func mouseUp(with _: NSEvent) {
        defaults.set(!isOn, forKey: key)
        needsDisplay = true
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        isHovered = false
    }

    override func draw(_: NSRect) {
        let highlighted = isHovered
        if highlighted {
            NSColor.selectedContentBackgroundColor.setFill()
            NSBezierPath(
                roundedRect: bounds.insetBy(dx: Self.horizontalInset, dy: 0),
                xRadius: 4,
                yRadius: 4
            ).fill()
        }
        let color: NSColor = highlighted ? .selectedMenuItemTextColor : .labelColor
        let font = NSFont.menuFont(ofSize: 0)
        let attributes: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color]
        let textY = (bounds.height - font.boundingRectForFont.height) / 2 + 1
        if isOn {
            NSAttributedString(string: "✓", attributes: attributes)
                .draw(at: NSPoint(x: Self.horizontalInset + 6, y: textY))
        }
        NSAttributedString(string: title, attributes: attributes)
            .draw(at: NSPoint(x: Self.horizontalInset + Self.checkColumn, y: textY))
    }

    private static func width(for title: String) -> CGFloat {
        let font = NSFont.menuFont(ofSize: 0)
        let textWidth = (title as NSString).size(withAttributes: [.font: font]).width
        return ceil(textWidth) + horizontalInset * 2 + checkColumn + 24
    }
}
