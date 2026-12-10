import Cocoa

// MARK: - Stats snapshot

struct PomodoroStats {
    var today = 0
    var week = 0
    var total = 0
    var streak = 0
    var longestStreak = 0

    var todayFocus = 0
    var weekFocus = 0
    var totalFocus = 0

    var todayCompleted = 0
    var todayPartial = 0
    var totalCompleted = 0

    var completionRate = 0.0
    var activeDays = 0
    var avgPerDay = 0
}

/// Compact form used in stat cards: "1h 05m", "25m".
func formatDuration(_ seconds: Int) -> String {
    let value = max(0, seconds)
    let hours = value / 3600
    let minutes = (value % 3600) / 60
    if hours > 0 {
        return String(format: "%dh %02dm", hours, minutes)
    }
    if minutes > 0 {
        return "\(minutes)m"
    }
    return "\(value)s"
}

/// Human readable form for menus and labels: "1 小时 05 分", "18 分", "20 秒".
func humanDuration(_ seconds: Int) -> String {
    let value = max(0, seconds)
    let hours = value / 3600
    let minutes = (value % 3600) / 60
    let secs = value % 60
    if hours > 0 {
        return "\(hours) 小时 \(String(format: "%02d", minutes)) 分"
    }
    if minutes > 0 {
        return secs > 0 ? "\(minutes) 分 \(secs) 秒" : "\(minutes) 分"
    }
    return "\(secs) 秒"
}

// MARK: - Heatmap grid

final class HeatmapView: NSView {
    private struct Cell {
        let rect: NSRect
        let date: Date
        let count: Int
    }

    var history: [String: Int] = [:] { didSet { needsDisplay = true } }
    var accent: NSColor = Phase.focus.accent { didSet { needsDisplay = true } }
    private(set) var weeks = 26

    private let cellSize: CGFloat = 13
    private let gap: CGFloat = 3
    private let labelWidth: CGFloat = 30
    private let topSpace: CGFloat = 20
    private let bottomSpace: CGFloat = 2

    private var cells: [Cell] = []
    private var startDate = Date()
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: "zh_CN")
        return calendar
    }()

    override var intrinsicContentSize: NSSize {
        let height = topSpace + 7 * (cellSize + gap) - gap + bottomSpace
        return NSSize(width: labelWidth + CGFloat(weeks) * (cellSize + gap), height: height)
    }

    static func color(for count: Int, accent: NSColor) -> NSColor {
        switch count {
        case 0: return NSColor.labelColor.withAlphaComponent(0.16)
        case 1...2: return accent.withAlphaComponent(0.30)
        case 3...4: return accent.withAlphaComponent(0.50)
        case 5...6: return accent.withAlphaComponent(0.74)
        default: return accent
        }
    }

    private func cellRect(week: Int, day: Int) -> NSRect {
        let x = labelWidth + CGFloat(week) * (cellSize + gap)
        let y = bounds.height - topSpace - cellSize - CGFloat(day) * (cellSize + gap)
        return NSRect(x: x.rounded(), y: y.rounded(), width: cellSize, height: cellSize)
    }

    private func rebuildCells() {
        let today = calendar.startOfDay(for: Date())
        let weekday = calendar.component(.weekday, from: today) // 1 = Sunday
        let mondayOffset = (weekday + 5) % 7                     // Monday = 0
        guard let monday = calendar.date(byAdding: .day, value: -mondayOffset, to: today),
              let start = calendar.date(byAdding: .day, value: -(weeks - 1) * 7, to: monday) else {
            return
        }
        startDate = start

        var result: [Cell] = []
        for week in 0..<weeks {
            for day in 0..<7 {
                guard let date = calendar.date(byAdding: .day, value: week * 7 + day, to: start) else { continue }
                if date > today { continue }
                result.append(Cell(rect: cellRect(week: week, day: day),
                                   date: date,
                                   count: history[Prefs.key(for: date)] ?? 0))
            }
        }
        cells = result
    }

    override func draw(_ dirtyRect: NSRect) {
        rebuildCells()
        drawMonthLabels()
        drawWeekdayLabels()

        for cell in cells {
            HeatmapView.color(for: cell.count, accent: accent).setFill()
            NSBezierPath(roundedRect: cell.rect, xRadius: 3, yRadius: 3).fill()
        }
    }

    private func drawMonthLabels() {
        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 9, weight: .regular),
            .foregroundColor: NSColor.tertiaryLabelColor,
        ]
        var lastMonth = -1
        for week in 0..<weeks {
            guard let monday = calendar.date(byAdding: .day, value: week * 7, to: startDate) else { continue }
            let month = calendar.component(.month, from: monday)
            guard month != lastMonth else { continue }
            lastMonth = month
            let x = labelWidth + CGFloat(week) * (cellSize + gap)
            ("\(month)月" as NSString).draw(at: NSPoint(x: x, y: bounds.height - 15), withAttributes: attributes)
        }
    }

    private func drawWeekdayLabels() {
        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 9, weight: .regular),
            .foregroundColor: NSColor.tertiaryLabelColor,
        ]
        let names = ["一", "三", "五"]
        for (index, day) in [0, 2, 4].enumerated() {
            let rect = cellRect(week: 0, day: day)
            let text = names[index] as NSString
            let size = text.size(withAttributes: attributes)
            text.draw(at: NSPoint(x: labelWidth - size.width - 7, y: rect.midY - size.height / 2),
                      withAttributes: attributes)
        }
    }

    override func layout() {
        super.layout()
        rebuildCells()
        registerTooltips()
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        rebuildCells()
        registerTooltips()
    }

    private func registerTooltips() {
        removeAllToolTips()
        guard window != nil else { return }
        for cell in cells {
            addToolTip(cell.rect, owner: self, userData: nil)
        }
    }

    @objc func view(_ view: NSView,
                    stringForToolTip tag: NSView.ToolTipTag,
                    point: CGPoint,
                    userData data: UnsafeMutableRawPointer?) -> String {
        guard let cell = cells.first(where: { $0.rect.contains(point) }) else { return "" }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "M月d日 EEEE"
        let day = formatter.string(from: cell.date)
        return cell.count == 0 ? "\(day) · 没有番茄钟" : "\(day) · \(cell.count) 个番茄钟"
    }
}

// MARK: - Legend

final class LegendView: NSView {
    var accent: NSColor = Phase.focus.accent { didSet { needsDisplay = true } }

    override var intrinsicContentSize: NSSize { NSSize(width: 112, height: 15) }

    override func draw(_ dirtyRect: NSRect) {
        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 10, weight: .regular),
            .foregroundColor: NSColor.tertiaryLabelColor,
        ]
        ("少" as NSString).draw(at: NSPoint(x: 0, y: 2), withAttributes: attributes)
        var x: CGFloat = 16
        for count in [0, 2, 4, 6, 8] {
            HeatmapView.color(for: count, accent: accent).setFill()
            NSBezierPath(roundedRect: NSRect(x: x, y: 1, width: 13, height: 13), xRadius: 3, yRadius: 3).fill()
            x += 16
        }
        ("多" as NSString).draw(at: NSPoint(x: x + 3, y: 2), withAttributes: attributes)
    }
}

// MARK: - Stats window (liquid glass)

final class StatsWindow: NSPanel {
    private let heatmap = HeatmapView()
    private let legend = LegendView()
    private let summary = NSTextField(labelWithString: "")

    private let todayCard = StatCard(title: "今日专注", showsBar: true)
    private let weekCard = StatCard(title: "本周专注")
    private let totalCard = StatCard(title: "累计专注")
    private let rateCard = StatCard(title: "完成率", showsBar: true)

    private static let windowSize = NSSize(width: 560, height: 400)

    init() {
        super.init(contentRect: NSRect(origin: .zero, size: StatsWindow.windowSize),
                   styleMask: [.titled, .closable, .miniaturizable, .fullSizeContentView],
                   backing: .buffered,
                   defer: false)
        title = "专注统计"
        titleVisibility = .hidden
        titlebarAppearsTransparent = true
        isMovableByWindowBackground = true
        backgroundColor = .clear
        isOpaque = false
        hasShadow = true
        isReleasedWhenClosed = false

        let width = StatsWindow.windowSize.width
        let height = StatsWindow.windowSize.height

        // Manual layout: Auto Layout inside a full-size-content panel kept
        // resizing/repositioning the window, so frames are explicit here.
        let content = GlassBackground(cornerRadius: 26)
        content.frame = NSRect(x: 0, y: 0, width: width, height: height)
        content.autoresizingMask = [.width, .height]
        contentView = content

        let heading = NSTextField(labelWithString: "专注统计")
        heading.font = .systemFont(ofSize: 18, weight: .semibold)
        heading.textColor = .labelColor
        heading.frame = NSRect(x: 26, y: height - 66, width: 200, height: 24)

        let windowLabel = NSTextField(labelWithString: "最近 26 周")
        windowLabel.font = .systemFont(ofSize: 11, weight: .regular)
        windowLabel.textColor = .tertiaryLabelColor
        windowLabel.alignment = .right
        windowLabel.frame = NSRect(x: width - 26 - 120, y: height - 62, width: 120, height: 15)

        summary.font = .systemFont(ofSize: 12, weight: .regular)
        summary.textColor = .secondaryLabelColor
        summary.lineBreakMode = .byTruncatingTail
        summary.frame = NSRect(x: 26, y: height - 90, width: width - 52, height: 16)

        let cardHeight: CGFloat = 86
        let cardY = height - 90 - 16 - cardHeight
        let cardGap: CGFloat = 10
        let cardWidth = (width - 52 - cardGap * 3) / 4
        let cards = [todayCard, weekCard, totalCard, rateCard]
        for (index, card) in cards.enumerated() {
            card.frame = NSRect(x: 26 + CGFloat(index) * (cardWidth + cardGap),
                                y: cardY, width: cardWidth, height: cardHeight)
            content.addSubview(card)
        }

        let heatY = cardY - 20 - heatmap.intrinsicContentSize.height
        heatmap.frame = NSRect(x: 26, y: heatY,
                               width: heatmap.intrinsicContentSize.width,
                               height: heatmap.intrinsicContentSize.height)

        legend.frame = NSRect(x: heatmap.frame.maxX - legend.intrinsicContentSize.width,
                              y: heatY - 12 - legend.intrinsicContentSize.height,
                              width: legend.intrinsicContentSize.width,
                              height: legend.intrinsicContentSize.height)

        content.addSubview(heading)
        content.addSubview(windowLabel)
        content.addSubview(summary)
        content.addSubview(heatmap)
        content.addSubview(legend)

        setContentSize(StatsWindow.windowSize)
        center()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func update(history: [String: Int], stats: PomodoroStats) {
        heatmap.history = history

        summary.stringValue = "今日 \(stats.today) 个 · 本周 \(stats.week) 个 · 总计 \(stats.total) 个 · 连续 \(stats.streak) 天 · 最长连续 \(stats.longestStreak) 天"

        let goal = CGFloat(max(1, Prefs.cycles * Prefs.focusMinutes * 60))

        todayCard.update(value: formatDuration(stats.todayFocus),
                         caption: "\(stats.today) 个番茄钟")
        todayCard.updateBar(completed: CGFloat(stats.todayCompleted) / goal,
                            partial: CGFloat(stats.todayPartial) / goal,
                            accent: Phase.focus.accent)

        weekCard.update(value: formatDuration(stats.weekFocus),
                        caption: "\(stats.week) 个番茄钟")

        totalCard.update(value: formatDuration(stats.totalFocus),
                         caption: stats.activeDays > 0
                             ? "\(stats.total) 个 · 日均 \(formatDuration(stats.avgPerDay))"
                             : "还没有记录")

        rateCard.update(value: "\(Int((stats.completionRate * 100).rounded()))%",
                        caption: "连续 \(stats.streak) 天")
        rateCard.updateBar(completed: CGFloat(stats.completionRate), partial: 0, accent: Phase.focus.accent)

        if !isVisible {
            center()
        }
    }
}
