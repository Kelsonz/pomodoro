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
