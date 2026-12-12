import Cocoa

// MARK: - Glass background

/// NSGlassEffectView swallows clicks; let them fall through so the window can still be dragged.
@available(macOS 26.0, *)
final class PassthroughGlassView: NSGlassEffectView {
    override func hitTest(_ point: NSPoint) -> NSView? { nil }
}

/// Liquid-glass container. Uses NSGlassEffectView on macOS 26+, NSVisualEffectView before that.
class GlassBackground: NSView {
    let cornerRadius: CGFloat

    var onHover: ((Bool) -> Void)? { didSet { updateTrackingAreas() } }
    private var hoverTracking: NSTrackingArea?

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let hoverTracking {
            removeTrackingArea(hoverTracking)
            self.hoverTracking = nil
        }
        guard onHover != nil else { return }
        let area = NSTrackingArea(rect: bounds,
                                  options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
                                  owner: self, userInfo: nil)
        addTrackingArea(area)
        hoverTracking = area
    }

    override func mouseEntered(with event: NSEvent) { onHover?(true) }
    override func mouseExited(with event: NSEvent) { onHover?(false) }

    init(cornerRadius: CGFloat, tint: NSColor? = nil, interactive: Bool = false) {
        self.cornerRadius = cornerRadius
        super.init(frame: .zero)
        wantsLayer = true
        layer?.cornerRadius = cornerRadius
        layer?.masksToBounds = true

        if #available(macOS 26.0, *) {
            let glass = PassthroughGlassView()
            glass.cornerRadius = cornerRadius
            glass.tintColor = tint
            glass.style = .regular
            if #available(macOS 27.0, *) {
                glass.effectIsInteractive = interactive
            }
            glass.translatesAutoresizingMaskIntoConstraints = false
            addSubview(glass)
            NSLayoutConstraint.activate([
                glass.topAnchor.constraint(equalTo: topAnchor),
                glass.bottomAnchor.constraint(equalTo: bottomAnchor),
                glass.leadingAnchor.constraint(equalTo: leadingAnchor),
                glass.trailingAnchor.constraint(equalTo: trailingAnchor),
            ])
        } else {
            let effect = NSVisualEffectView()
            effect.material = .hudWindow
            effect.blendingMode = .behindWindow
            effect.state = .active
            effect.wantsLayer = true
            effect.layer?.cornerRadius = cornerRadius
            effect.layer?.masksToBounds = true
            effect.autoresizingMask = [.width, .height]
            addSubview(effect)
        }

    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
}

// MARK: - Buttons

/// Lets a click land on the button even when the panel is not the key window yet.
final class FirstMouseButton: NSButton {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

func makeGlassButton(title: String, target: AnyObject?, action: Selector, keyEquivalent: String = "") -> NSButton {
    let button = FirstMouseButton(title: title, target: target, action: action)
    if #available(macOS 26.0, *) {
        button.bezelStyle = .glass
    } else {
        button.bezelStyle = .rounded
    }
    button.controlSize = .large
    button.font = .systemFont(ofSize: 12, weight: .medium)
    button.keyEquivalent = keyEquivalent
    return button
}

// MARK: - Today progress bar

/// Capsule showing today's completed time (solid) and unfinished time (translucent).
final class TodayBarView: NSView {
    var completedFraction: CGFloat = 0 { didSet { needsDisplay = true } }
    var partialFraction: CGFloat = 0 { didSet { needsDisplay = true } }
    var accent: NSColor = Phase.focus.accent { didSet { needsDisplay = true } }
    var segments = 4 { didSet { needsDisplay = true } }

    override func draw(_ dirtyRect: NSRect) {
        guard bounds.width > 0, bounds.height > 0 else { return }
        let count = max(1, segments)
        let gap: CGFloat = 3
        let segmentWidth = max(1, (bounds.width - gap * CGFloat(count - 1)) / CGFloat(count))
        let radius = bounds.height / 2
        let solid = max(0, completedFraction)
        let partial = max(0, partialFraction)

        for index in 0..<count {
            let x = CGFloat(index) * (segmentWidth + gap)
            let rect = NSRect(x: x, y: 0, width: segmentWidth, height: bounds.height)

            NSColor.labelColor.withAlphaComponent(0.12).setFill()
            NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius).fill()

            let start = CGFloat(index) / CGFloat(count)
            let end = CGFloat(index + 1) / CGFloat(count)
            let solidFill = min(1, max(0, (solid - start) / (end - start)))
            let totalFill = min(1, max(0, (solid + partial - start) / (end - start)))

            if solidFill > 0.001 {
                let width = min(segmentWidth, max(segmentWidth * solidFill, bounds.height))
                accent.setFill()
                NSBezierPath(roundedRect: NSRect(x: x, y: 0, width: width, height: bounds.height),
                             xRadius: radius, yRadius: radius).fill()
            }
            if totalFill > solidFill + 0.001 {
                let offset = segmentWidth * solidFill
                let width = min(segmentWidth - offset, max(segmentWidth * (totalFill - solidFill), bounds.height))
                if width > 0 {
                    accent.withAlphaComponent(0.35).setFill()
                    NSBezierPath(roundedRect: NSRect(x: x + offset, y: 0, width: width, height: bounds.height),
                                 xRadius: radius, yRadius: radius).fill()
                }
            }
        }
    }
}

// MARK: - Stat card

final class StatCard: GlassBackground {
    private let titleLabel = NSTextField(labelWithString: "")
    private let valueLabel = NSTextField(labelWithString: "")
    private let captionLabel = NSTextField(labelWithString: "")
    private let bar = TodayBarView()

    private let showsBar: Bool

    init(title: String, showsBar: Bool = false) {
        self.showsBar = showsBar
        super.init(cornerRadius: 14, tint: nil, interactive: false)

        titleLabel.stringValue = title
        titleLabel.font = .systemFont(ofSize: 11, weight: .medium)
        titleLabel.textColor = .secondaryLabelColor

        valueLabel.font = .monospacedDigitSystemFont(ofSize: 21, weight: .semibold)
        valueLabel.textColor = .labelColor
        valueLabel.lineBreakMode = .byClipping

        captionLabel.font = .systemFont(ofSize: 10, weight: .regular)
        captionLabel.textColor = .tertiaryLabelColor
        captionLabel.lineBreakMode = .byTruncatingTail

        bar.segments = 1
        bar.isHidden = !showsBar

        for view in [titleLabel, valueLabel, captionLabel, bar] {
            view.translatesAutoresizingMaskIntoConstraints = false
            addSubview(view)
        }

        var constraints = [
            titleLabel.topAnchor.constraint(equalTo: topAnchor, constant: 10),
            titleLabel.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 12),

            valueLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 2),
            valueLabel.leadingAnchor.constraint(equalTo: titleLabel.leadingAnchor),
            valueLabel.trailingAnchor.constraint(lessThanOrEqualTo: trailingAnchor, constant: -8),

            captionLabel.topAnchor.constraint(equalTo: valueLabel.bottomAnchor, constant: 2),
            captionLabel.leadingAnchor.constraint(equalTo: titleLabel.leadingAnchor),
            captionLabel.trailingAnchor.constraint(lessThanOrEqualTo: trailingAnchor, constant: -8),
        ]

        if showsBar {
            constraints += [
                bar.topAnchor.constraint(equalTo: captionLabel.bottomAnchor, constant: 6),
                bar.leadingAnchor.constraint(equalTo: titleLabel.leadingAnchor),
                bar.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -12),
                bar.heightAnchor.constraint(equalToConstant: 4),
                bar.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -10),
            ]
        } else {
            constraints += [
                captionLabel.bottomAnchor.constraint(lessThanOrEqualTo: bottomAnchor, constant: -10),
            ]
        }

        NSLayoutConstraint.activate(constraints)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func update(value: String, caption: String) {
        valueLabel.stringValue = value
        captionLabel.stringValue = caption
    }

    func updateBar(completed: CGFloat, partial: CGFloat, accent: NSColor) {
        guard showsBar else { return }
        bar.completedFraction = completed
        bar.partialFraction = partial
        bar.accent = accent
    }
}

// MARK: - Menu item view

/// Rich menu row: progress ring plus today's numbers, drawn as one custom view.
final class TodayMenuView: NSView {
    private let titleText: String
    private let subtitleText: String
    private let fraction: CGFloat

    init(title: String, subtitle: String, fraction: CGFloat) {
        self.titleText = title
        self.subtitleText = subtitle
        self.fraction = min(1, max(0, fraction))
        super.init(frame: NSRect(x: 0, y: 0, width: 244, height: 44))
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override var intrinsicContentSize: NSSize { NSSize(width: 244, height: 44) }

    override func draw(_ dirtyRect: NSRect) {
        let accent = Phase.focus.accent
        let center = NSPoint(x: 20, y: bounds.midY)
        let radius: CGFloat = 8

        let track = NSBezierPath()
        track.appendArc(withCenter: center, radius: radius, startAngle: 0, endAngle: 360)
        track.lineWidth = 2.5
        NSColor.labelColor.withAlphaComponent(0.18).setStroke()
        track.stroke()

        if fraction > 0.01 {
            let arc = NSBezierPath()
            arc.appendArc(withCenter: center, radius: radius,
                          startAngle: 90, endAngle: 90 - 360 * fraction, clockwise: true)
            arc.lineWidth = 2.5
            arc.lineCapStyle = .round
            accent.setStroke()
            arc.stroke()
        }

        let titleAttributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 13, weight: .medium),
            .foregroundColor: NSColor.labelColor,
        ]
        let subtitleAttributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 11, weight: .regular),
            .foregroundColor: NSColor.secondaryLabelColor,
        ]

        (titleText as NSString).draw(at: NSPoint(x: 38, y: 22), withAttributes: titleAttributes)
        (subtitleText as NSString).draw(at: NSPoint(x: 38, y: 5), withAttributes: subtitleAttributes)
    }
}

// MARK: - Thin progress line

final class ProgressLineView: NSView {
    var progress: CGFloat = 0 { didSet { needsDisplay = true } }
    var color: NSColor = Phase.focus.accent { didSet { needsDisplay = true } }

    override func draw(_ dirtyRect: NSRect) {
        guard bounds.width > 0, bounds.height > 0 else { return }
        let radius = bounds.height / 2
        NSColor.labelColor.withAlphaComponent(0.14).setFill()
        NSBezierPath(roundedRect: bounds, xRadius: radius, yRadius: radius).fill()

        let width = bounds.width * min(1, max(0, progress))
        guard width > 0.5 else { return }
        color.setFill()
        NSBezierPath(roundedRect: NSRect(x: 0, y: 0, width: max(width, bounds.height), height: bounds.height),
                     xRadius: radius, yRadius: radius).fill()
    }
}

// MARK: - Variety caption style

enum Huazi {
    struct Family {
        let id: String
        let title: String
        let faces: [String]
    }

    static func families() -> [Family] {
        var list = [
            Family(id: "songti", title: "宋体-简", faces: ["STSongti-SC-Regular", "STSongti-SC-Bold", "STSongti-SC-Black"]),
            Family(id: "kaiti", title: "楷体-简", faces: ["STKaitiSC-Regular", "STKaitiSC-Bold"]),
            Family(id: "yuanti", title: "圆体-简", faces: ["STYuanti-SC-Light", "STYuanti-SC-Regular", "STYuanti-SC-Bold"]),
        ]
        for family in NSFontManager.shared.availableFontFamilies where isZikutang(family) {
            let members = NSFontManager.shared.availableMembers(ofFontFamily: family) ?? []
            let faces = members.compactMap { $0.first as? String }
            if !faces.isEmpty {
                list.append(Family(id: "zikutang:" + family, title: "字酷堂楷书", faces: faces))
            }
        }
        return list
    }

    static func isZikutang(_ family: String) -> Bool {
        family.contains("字酷堂") || family.lowercased().contains("zikutang")
    }

    static func currentFamily() -> Family {
        let all = families()
        return all.first { $0.id == Prefs.huaziFamily } ?? all[0]
    }

    static func family(id: String) -> Family? {
        families().first { $0.id == id }
    }

    static func font(size: CGFloat, familyID: String? = nil) -> NSFont {
        let family = familyID.flatMap(family(id:)) ?? currentFamily()
        for face in family.faces {
            if let font = NSFont(name: face, size: size) {
                return font
            }
        }
        return NSFont.systemFont(ofSize: size)
    }

    static func styled(_ text: String, size: CGFloat) -> NSAttributedString {
        let primary = font(size: size)
        // CJK faces rarely carry kaomoji glyphs; route those through the system font.
        let symbols = NSFont.systemFont(ofSize: size)

        func attributes(_ font: NSFont) -> [NSAttributedString.Key: Any] {
            [.font: font, .foregroundColor: NSColor.labelColor]
        }

        let result = NSMutableAttributedString()
        var run = ""
        var runIsCJK: Bool?

        func flush() {
            guard !run.isEmpty, let isCJK = runIsCJK else { return }
            result.append(NSAttributedString(string: run, attributes: attributes(isCJK ? primary : symbols)))
            run = ""
        }

        for character in text {
            let isCJK = Self.isCJK(character)
            if runIsCJK != isCJK {
                flush()
                runIsCJK = isCJK
            }
            run.append(character)
        }
        flush()
        return result
    }

    static func isCJK(_ character: Character) -> Bool {
        guard let scalar = character.unicodeScalars.first else { return false }
        switch scalar.value {
        case 0x4E00...0x9FFF, 0x3400...0x4DBF, 0xF900...0xFAFF:
            return true
        default:
            return false
        }
    }
}

// MARK: - Pixel tomato animation

final class PixelTomatoView: NSView {
    private var timer: Timer?
    private var tick = 0
    var color: NSColor = NSColor.labelColor.withAlphaComponent(0.55) { didSet { needsDisplay = true } }

    private let base: [[UInt8]] = [
        [0, 0, 1, 1, 0, 0, 0, 0],
        [0, 1, 1, 1, 1, 0, 0, 0],
        [1, 1, 1, 1, 1, 1, 0, 0],
        [1, 1, 1, 1, 1, 1, 1, 0],
        [1, 1, 1, 1, 1, 1, 1, 0],
        [0, 1, 1, 1, 1, 1, 0, 0],
        [0, 0, 1, 1, 1, 0, 0, 0],
        [0, 0, 0, 0, 0, 0, 0, 0],
    ]

    private func empty() -> [[UInt8]] { Array(repeating: Array(repeating: 0, count: 8), count: 8) }

    private func squashed(_ mask: [[UInt8]]) -> [[UInt8]] {
        var rows = mask
        rows.removeLast()
        rows.insert(Array(repeating: 0, count: 8), at: 0)
        return rows
    }

    private func rotated(_ mask: [[UInt8]], _ times: Int) -> [[UInt8]] {
        var current = mask
        for _ in 0..<(times % 4) {
            var next = empty()
            for y in 0..<8 {
                for x in 0..<8 {
                    next[x][7 - y] = current[y][x]
                }
            }
            current = next
        }
        return current
    }

    private func cropped(_ mask: [[UInt8]]) -> [[UInt8]] {
        var rows = mask
        for y in 0..<8 {
            for x in 0..<8 where x == 0 || x == 7 || y == 0 {
                rows[y][x] = 0
            }
        }
        return rows
    }

    private func frame(at index: Int) -> (mask: [[UInt8]], alpha: CGFloat, dx: Int, dy: Int) {
        let pattern = (index / 24) % 10
        let t = index % 24
        switch pattern {
        case 0:
            return (base, 0.55, 0, t % 2)
        case 1:
            return (t % 2 == 0 ? base : squashed(base), 0.55, 0, 0)
        case 2:
            return (t % 6 < 3 ? base : empty(), 0.55, 0, 0)
        case 3:
            let phase = Double(t % 12) / 12 * 2 * Double.pi
            return (base, 0.35 + 0.35 * CGFloat((sin(phase) + 1) / 2), 0, 0)
        case 4:
            return (rotated(base, t % 4), 0.55, 0, 0)
        case 5:
            return (base, 0.55, [0, 1, 2, 1][t % 4] - 1, 0)
        case 6:
            return (base, [0.25, 0.5, 0.8][t % 3], 0, 0)
        case 7:
            var rows = base
            for y in 0..<8 where y < (t % 8) {
                rows[y] = Array(repeating: 0, count: 8)
            }
            return (rows, 0.55, 0, 0)
        case 8:
            return (cropped(base), 0.55, 0, t % 3)
        default:
            let step = t % 4
            return (base, 0.55, 0, step == 3 ? -1 : 0)
        }
    }

    override func draw(_ dirtyRect: NSRect) {
        let grid = 8
        let cell = min(bounds.width, bounds.height) / CGFloat(grid)
        let (mask, alpha, dx, dy) = frame(at: tick)
        color.withAlphaComponent(alpha).setFill()
        for (row, line) in mask.enumerated() {
            for (col, on) in line.enumerated() where on == 1 {
                let x = CGFloat(col + dx) * cell
                let y = bounds.height - CGFloat(row + 1) * cell + CGFloat(dy) * cell
                NSRect(x: x, y: y, width: cell, height: cell).fill()
            }
        }
    }

    func startAnimating() {
        guard timer == nil else { return }
        let timer = Timer(timeInterval: 0.4, repeats: true) { [weak self] _ in
            guard let self else { return }
            self.tick &+= 1
            self.needsDisplay = true
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    func stopAnimating() {
        timer?.invalidate()
        timer = nil
    }
}

// MARK: - Click-through label

final class PassthroughLabel: NSTextField {
    override func hitTest(_ point: NSPoint) -> NSView? { nil }
}

// MARK: - Wrapped text block (reliable CJK wrapping)

final class MultilineTextView: NSView {
    var text: String = "" { didSet { needsDisplay = true } }
    var font: NSFont = .systemFont(ofSize: 10.5) { didSet { needsDisplay = true } }
    var textColor: NSColor = .secondaryLabelColor { didSet { needsDisplay = true } }
    var alignment: NSTextAlignment = .left { didSet { needsDisplay = true } }

    private func attributes() -> [NSAttributedString.Key: Any] {
        let style = NSMutableParagraphStyle()
        style.lineBreakMode = .byWordWrapping
        style.alignment = alignment
        return [.font: font, .foregroundColor: textColor, .paragraphStyle: style]
    }

    func measuredHeight(width: CGFloat) -> CGFloat {
        guard !text.isEmpty else { return 0 }
        let rect = (text as NSString).boundingRect(
            with: NSSize(width: width, height: .greatestFiniteMagnitude),
            options: [.usesLineFragmentOrigin, .usesFontLeading],
            attributes: attributes())
        return ceil(rect.height)
    }

    override func draw(_ dirtyRect: NSRect) {
        guard !text.isEmpty, bounds.width > 0 else { return }
        let height = min(measuredHeight(width: bounds.width), bounds.height)
        let rect = NSRect(x: 0, y: bounds.height - height, width: bounds.width, height: height)
        (text as NSString).draw(with: rect,
                                options: [.usesLineFragmentOrigin, .usesFontLeading],
                                attributes: attributes())
    }
}

// MARK: - Mini progress ring

final class MiniRingView: NSView {
    var progress: CGFloat = 0 { didSet { needsDisplay = true } }
    var color: NSColor = .systemRed { didSet { needsDisplay = true } }

    override func draw(_ dirtyRect: NSRect) {
        let lineWidth: CGFloat = 2.5
        let rect = bounds.insetBy(dx: lineWidth / 2 + 0.5, dy: lineWidth / 2 + 0.5)
        guard rect.width > 0 else { return }

        let track = NSBezierPath(ovalIn: rect)
        track.lineWidth = lineWidth
        color.withAlphaComponent(0.18).setStroke()
        track.stroke()

        let clamped = min(1, max(0, progress))
        guard clamped > 0.001 else { return }
        let center = NSPoint(x: rect.midX, y: rect.midY)
        let radius = rect.width / 2
        let arc = NSBezierPath()
        arc.appendArc(withCenter: center, radius: radius,
                      startAngle: 90, endAngle: 90 - 360 * clamped,
                      clockwise: true)
        arc.lineWidth = lineWidth
        arc.lineCapStyle = .round
        color.setStroke()
        arc.stroke()
    }
}
