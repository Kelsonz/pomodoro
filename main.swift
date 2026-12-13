import Cocoa
import UserNotifications

// MARK: - Preferences

struct Preset {
    let name: String
    let focus: Int
    let short: Int
    let long: Int
}

let focusMoods = ["(๑•̀ㅂ•́)و✧", "(ง •̀_•́)ง", "( ˘•ω•˘ )", "(｡•̀ᴗ-)✧", "( •̀ ω •́ )✧", "(๑˃̵ᴗ˂̵)و", "(¬‿¬)", "(｀・ω・´)"]
let breakMoods = ["(っ˘ω˘ς )", "( ˘▽˘)っ♨", "(￣▽￣)ノ", "(－_－) zzZ", "(ᵕ—ᴗ—)", "(´｡• ᵕ •｡`)", "( ˘ ³˘)♥"]
let restMoods = ["(－_－) zzZ", "( ˘ω˘ )…", "(￣o￣) zzZ", "(´-ω-`)", "(ᵕ—ᴗ—)…", "(∪.∪ )...zzz"]

let scheduleNamePool = [
    "（￣ー￣）今天也在假装努力", "（´-`）先坐一会儿", "（・ω・）慢慢来，比较快", "（￣▽￣）摸鱼也要有节奏", "（´・ω・`）认真发呆",
    "（｀・ω・´）装模作样", "（￣～￣）沉默地干活", "（・_・）今天不想说话", "（¬_¬）假装很专注", "（￣ω￣）安静地卷",
    "（´∀｀）慢慢摸", "（￣^￣）不想被打扰", "（・へ・）面无表情地加油", "（￣ ￣）冷眼旁观", "（´ω`）先做五分钟",
    "（￣ー￣）今天也要稳住", "（・ω・）平平淡淡才是真", "（￣▽￣）反正也不会更糟", "（´-`）假装很有计划", "（・_・）认真拖延",
    "（￣ω￣）冷静地摆烂", "（´・ω・`）先喝口水", "（￣^￣）不想解释", "（・へ・）面无表情地努力", "（￣ ￣）看淡一切",
    "（´ω`）今天也要早点睡", "（￣ー￣）不急，慢慢来", "（・ω・）做一点算一点", "（￣▽￣）摸鱼大师", "（´-`）假装很忙",
    "（・_・）面无表情地卷", "（￣ω￣）冷静一下", "（´∀｀）今天也要稳住", "（￣^￣）不想上班", "（・へ・）安静地熬",
    "（￣ ￣）事不关己", "（´ω`）先活过这一小时", "（￣ー￣）今天也要假装", "（・ω・）慢慢磨", "（￣▽￣）随便做做",
    "（´-`）先坐满二十五分钟", "（・_・）认真走神", "（￣ω￣）冷静地摸", "（´・ω・`）今天也要活着", "（￣^￣）不想理人",
    "（・へ・）面无表情地活着", "（￣ ￣）就这样吧", "（´ω`）先发会儿呆", "（￣ー￣）再撑一下", "（・ω・）今天也还行",
]

let presets: [Preset] = [
    Preset(name: "经典 25 / 5 / 15", focus: 25, short: 5, long: 15),
    Preset(name: "深度 50 / 10 / 20", focus: 50, short: 10, long: 20),
    Preset(name: "轻量 15 / 3 / 10", focus: 15, short: 3, long: 10),
]

struct Prefs {
    static let d = UserDefaults.standard

    static func registerDefaults() {
        d.register(defaults: [
            "focusMinutes": 25,
            "shortMinutes": 5,
            "longMinutes": 15,
            "cycles": 4,
            "soundEnabled": true,
            "completedToday": 0,
            "completedDate": "",
            "restWindows": "12:00-13:30, 22:30-07:00",
            "holidayDates": "",
            "restOnWeekends": true,
            "calendarSyncEnabled": true,
            "calendarIdentifier": CalendarTarget.autoIdentifier,
            "eventTitle": "",
            "huaziSize": 15,
            "thumbnailMode": true,
            "thumbnailSeconds": true,
            "autoCollapse": true,
            "quoteText": "",
            "quoteAuthor": "",
            "quoteDate": "",
            "quoteSize": 12,
            "thumbFocusStyle": "countdown",
            "thumbRestStyle": "clock",
            "quoteFamily": "",
            "quoteLogPath": "",
            "quoteAutoRefresh": true,
            "quoteRefreshMinutes": 15,
        ])
    }

    static var focusMinutes: Int { max(1, d.integer(forKey: "focusMinutes")) }
    static var shortMinutes: Int { max(1, d.integer(forKey: "shortMinutes")) }
    static var longMinutes: Int { max(1, d.integer(forKey: "longMinutes")) }
    static var cycles: Int { max(1, min(8, d.integer(forKey: "cycles"))) }
    static var soundEnabled: Bool { d.bool(forKey: "soundEnabled") }

    static var restWindowsText: String { d.string(forKey: "restWindows") ?? "" }
    static var holidayDatesText: String { d.string(forKey: "holidayDates") ?? "" }
    static var restOnWeekends: Bool { d.bool(forKey: "restOnWeekends") }
    static var calendarSyncEnabled: Bool { d.bool(forKey: "calendarSyncEnabled") }
    static var calendarIdentifier: String { d.string(forKey: "calendarIdentifier") ?? CalendarTarget.autoIdentifier }
    static var eventTitle: String { d.string(forKey: "eventTitle") ?? "" }
    static var huaziFamily: String {
        if let stored = d.string(forKey: "huaziFamily") { return stored }
        if let family = NSFontManager.shared.availableFontFamilies.first(where: { Huazi.isZikutang($0) }) {
            return "zikutang:" + family
        }
        return "songti"
    }
    static var huaziSize: Int { max(11, min(22, d.integer(forKey: "huaziSize"))) }
    static var thumbnailMode: Bool { d.bool(forKey: "thumbnailMode") }
    static var thumbnailSeconds: Bool { d.bool(forKey: "thumbnailSeconds") }
    static var autoCollapse: Bool { d.bool(forKey: "autoCollapse") }
    static var quoteText: String { d.string(forKey: "quoteText") ?? "" }
    static var quoteAuthor: String { d.string(forKey: "quoteAuthor") ?? "" }
    static var quoteDate: String { d.string(forKey: "quoteDate") ?? "" }
    static var quoteSize: Int { max(8, min(18, d.integer(forKey: "quoteSize"))) }
    static var quoteFamily: String { d.string(forKey: "quoteFamily") ?? "" }
    static var quoteLogPath: String { d.string(forKey: "quoteLogPath") ?? "" }
    static var quoteAutoRefresh: Bool { d.bool(forKey: "quoteAutoRefresh") }
    static var quoteRefreshMinutes: Int { max(1, d.integer(forKey: "quoteRefreshMinutes")) }
    static var thumbFocusStyle: String { d.string(forKey: "thumbFocusStyle") ?? "countdown" }
    static var thumbRestStyle: String { d.string(forKey: "thumbRestStyle") ?? "clock" }

    static func color(from text: String) -> NSColor {
        let parts = text.split(separator: ",").compactMap { Double($0.trimmingCharacters(in: .whitespaces)) }
        guard parts.count == 4 else { return .white }
        return NSColor(srgbRed: parts[0], green: parts[1], blue: parts[2], alpha: parts[3])
    }

    static func string(from color: NSColor) -> String {
        guard let c = color.usingColorSpace(.sRGB) else { return "1,1,1,1" }
        return String(format: "%.3f,%.3f,%.3f,%.3f", c.redComponent, c.greenComponent, c.blueComponent, c.alphaComponent)
    }

    static var restWindows: [RestWindow] { parseRestWindows(restWindowsText) }
    static var holidays: Set<String> {
        Set(holidayDatesText
            .split(whereSeparator: { $0 == "," || $0 == "\n" || $0 == " " || $0 == ";" })
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty })
    }

    static func saveSession(phase: Phase, total: Int, remaining: Int, running: Bool) {
        d.set(phase.rawValue, forKey: "sessionPhase")
        d.set(total, forKey: "sessionTotal")
        d.set(remaining, forKey: "sessionRemaining")
        d.set(running, forKey: "sessionRunning")
        d.set(Date().timeIntervalSince1970, forKey: "sessionSavedAt")
    }

    static let keyFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    static func key(for date: Date) -> String { keyFormatter.string(from: date) }

    static func intDict(_ key: String) -> [String: Int] {
        guard let raw = d.dictionary(forKey: key) else { return [:] }
        var result: [String: Int] = [:]
        for (day, value) in raw {
            if let number = value as? Int {
                result[day] = number
            } else if let number = value as? NSNumber {
                result[day] = number.intValue
            } else if let text = value as? String, let number = Int(text) {
                result[day] = number
            }
        }
        return result
    }

    /// Daily completed pomodoros keyed by yyyy-MM-dd, used by the heatmap.
    static var history: [String: Int] {
        get { intDict("history") }
        set { d.set(newValue, forKey: "history") }
    }

    /// Daily seconds spent in focus phase, including unfinished pomodoros.
    static var focusSeconds: [String: Int] {
        get { intDict("focusSeconds") }
        set { d.set(newValue, forKey: "focusSeconds") }
    }

    /// Daily seconds that belonged to *completed* pomodoros, used to derive partial time.
    static var completedSeconds: [String: Int] {
        get { intDict("completedSeconds") }
        set { d.set(newValue, forKey: "completedSeconds") }
    }
}

// MARK: - Phase

enum Phase: String {
    case focus, short, long

    var title: String {
        switch self {
        case .focus: return "专注"
        case .short: return "短休息"
        case .long: return "长休息"
        }
    }

    var emoji: String {
        switch self {
        case .focus: return "🍅"
        case .short: return "☕️"
        case .long: return "🌴"
        }
    }

    var accent: NSColor {
        switch self {
        case .focus: return NSColor(srgbRed: 0.91, green: 0.30, blue: 0.25, alpha: 1)
        case .short: return NSColor(srgbRed: 0.20, green: 0.62, blue: 0.42, alpha: 1)
        case .long: return NSColor(srgbRed: 0.16, green: 0.51, blue: 0.62, alpha: 1)
        }
    }
}

// MARK: - Views

final class Panel: NSPanel {
    var onSpace: (() -> Void)?

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    override func cancelOperation(_ sender: Any?) {
        orderOut(nil)
    }

    override func keyDown(with event: NSEvent) {
        if event.keyCode == 49, let onSpace = onSpace {
            onSpace()
            return
        }
        super.keyDown(with: event)
    }
}

final class RingView: NSView {
    var progress: CGFloat = 1 { didSet { needsDisplay = true } }
    var color: NSColor = Phase.focus.accent { didSet { needsDisplay = true } }
    var dimmed = false { didSet { needsDisplay = true } }

    override func draw(_ dirtyRect: NSRect) {
        let lineWidth: CGFloat = 10
        let radius = min(bounds.width, bounds.height) / 2 - lineWidth
        let center = NSPoint(x: bounds.midX, y: bounds.midY)

        let track = NSBezierPath()
        track.appendArc(withCenter: center, radius: radius, startAngle: 0, endAngle: 360)
        track.lineWidth = lineWidth
        NSColor.quaternaryLabelColor.setStroke()
        track.stroke()

        guard progress > 0.0001 else { return }

        let start: CGFloat = 90
        let end = 90 - 360 * progress
        let arc = NSBezierPath()
        arc.appendArc(withCenter: center, radius: radius,
                      startAngle: start, endAngle: end, clockwise: end < start)
        arc.lineWidth = lineWidth
        arc.lineCapStyle = .round
        (dimmed ? color.withAlphaComponent(0.35) : color).setStroke()
        arc.stroke()
    }
}

// MARK: - App

final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate, UNUserNotificationCenterDelegate, NSTextFieldDelegate {
    var statusItem: NSStatusItem!
    var panel: Panel!
    var ringView: RingView!
    var timeLabel: NSTextField!
    var todayBar: TodayBarView!
    var tomatoSolid: NSTextField!
    var tomatoGhost: NSTextField!
    var tomatoExtra: NSTextField!
    var moodLabel: NSTextField!
    var primaryButton: NSButton!

    var ticker: Timer?
    var autoHideTimer: Timer?
    var pointerInside = false

    var phase: Phase = .focus
    var totalSeconds = 25 * 60
    var remaining = 25 * 60
    var running = false

    var statsWindow: StatsWindow?
    var settingsWindow: SettingsWindow?
    var notificationStatus: UNAuthorizationStatus = .notDetermined

    var restState: RestState = .none
    var restOverride = false
    var resetButton: NSButton!
    var skipButton: NSButton!
    var calendarButton: NSButton!
    var titleField: NSTextField!
    var thumbnail: Panel!
    var thumbTimeLabel: NSTextField!
    var thumbDetailLabel: NSTextField!
    var thumbTomatoLabel: NSTextField!
    var thumbPixel: PixelTomatoView!
    var thumbRing: MiniRingView!
    var thumbRefreshButton: NSButton!
    var thumbQuoteLabel: MultilineTextView!
    var thumbQuoteAuthorLabel: NSTextField!
    var dailyQuoteText = ""
    var dailyQuoteAuthor = ""
    var quoteRequestInFlight = false
    var quotePool: [String] = []
    var quoteIndex = 0
    var quoteSourceKind = "douban"
    var quoteAuthorSource = "豆瓣图书搜索"
    var quoteTimer: Timer?
    var sessionScheduleTitle = ""
    var lastExpandTime = Date.distantPast
    var pixelTomato: PixelTomatoView?

    // MARK: Lifecycle

    func applicationDidFinishLaunching(_ notification: Notification) {
        Prefs.registerDefaults()
        migrateHistoryIfNeeded()
        NSApp.setActivationPolicy(.accessory)
        installMainMenu()
        buildStatusItem()
        buildPanel()
        buildThumbnail()
        refreshDailyQuote()
        startQuoteAutoRefresh()
        requestNotificationPermission()
        startTicker()

        bootstrapSession()
        presentPanel(activating: false)
        if Prefs.calendarSyncEnabled {
            CalendarSync.shared.requestAccess { [weak self] _ in
                DispatchQueue.main.async { self?.refreshCalendarMenu() }
            }
        }

        if CommandLine.arguments.contains("-autoExpand") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 9.5) {
                self.expandThumbnail()
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    print("EXPAND thumbnail frame=", self.thumbnail.frame, "panel frame=", self.panel.frame)
                }
            }
        }

        if CommandLine.arguments.contains("-testQuoteLog") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                self.cycleQuote()
                DispatchQueue.main.asyncAfter(deadline: .now() + 4) {
                    print("QUOTE LOG PATH:", self.quoteLogFilePath())
                    print((try? String(contentsOfFile: self.quoteLogFilePath(), encoding: .utf8)) ?? "no file")
                }
            }
        }

        if CommandLine.arguments.contains("-testDoubleClick") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { self.runDoubleClickTest() }
        }

        if CommandLine.arguments.contains("-showSettings") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { self.showSettings() }
        }

        if CommandLine.arguments.contains("-showStats") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { self.showStats() }
        }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showPanel()
        return true
    }

    func installMainMenu() {
        let mainMenu = NSMenu()
        let appItem = NSMenuItem()
        mainMenu.addItem(appItem)
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: "退出番茄钟", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appItem.submenu = appMenu
        NSApp.mainMenu = mainMenu
    }

    // MARK: Timer engine

    func durationSeconds(for phase: Phase) -> Int {
        switch phase {
        case .focus: return Prefs.focusMinutes * 60
        case .short: return Prefs.shortMinutes * 60
        case .long: return Prefs.longMinutes * 60
        }
    }

    func begin(phase: Phase, autostart: Bool) {
        self.phase = phase
        totalSeconds = durationSeconds(for: phase)
        remaining = totalSeconds
        running = autostart
        if phase == .focus && Prefs.eventTitle.isEmpty {
            sessionScheduleTitle = scheduleNamePool.randomElement() ?? "专注 \(Prefs.focusMinutes) 分钟"
        }
        updateMood()
        Prefs.saveSession(phase: phase, total: totalSeconds, remaining: remaining, running: running)
        refresh()
    }

    func updateMood() {
        let pool = phase == .focus ? focusMoods : breakMoods
        moodLabel?.stringValue = pool.randomElement() ?? ""
    }

    func startTicker() {
        ticker?.invalidate()
        let timer = Timer(timeInterval: 1, target: self, selector: #selector(tick), userInfo: nil, repeats: true)
        RunLoop.main.add(timer, forMode: .common)
        ticker = timer
    }

    @objc func tick() {
        let previous = restState
        restState = evaluateRestState(at: Date())
        if restState.isResting && !previous.isResting && !restOverride {
            handleRestEntry()
        }
        if restOverride, case let .resting(_, end, _) = restState, Date() >= end {
            restOverride = false
        }

        guard running else {
            refresh()
            return
        }

        remaining -= 1
        if phase == .focus {
            recordFocusSecond()
        }
        Prefs.saveSession(phase: phase, total: totalSeconds, remaining: remaining, running: running)
        if remaining <= 0 {
            finishPhase()
        } else {
            refresh()
        }
    }

    func finishPhase() {
        running = false
        playChime()

        if phase == .focus {
            recordCompletion()
            CalendarSync.shared.logFocus(start: Date().addingTimeInterval(-Double(totalSeconds)),
                                         end: Date(),
                                         minutes: max(1, totalSeconds / 60),
                                         title: currentEventTitle(minutes: max(1, totalSeconds / 60)))
            let count = completedToday()
            if count % Prefs.cycles == 0 {
                notify(title: "🍅 专注完成", body: "已完成 \(count) 个番茄钟，去长休息 \(Prefs.longMinutes) 分钟")
                begin(phase: .long, autostart: true)
            } else {
                notify(title: "🍅 专注完成", body: "休息 \(Prefs.shortMinutes) 分钟，回来继续")
                begin(phase: .short, autostart: true)
            }
        } else {
            notify(title: "休息结束", body: "开始新一轮专注 \(Prefs.focusMinutes) 分钟")
            begin(phase: .focus, autostart: true)
        }
        announce()
        refreshStatsIfVisible()
    }

    /// Bring the panel to the front (without stealing keyboard focus) when a phase ends,
    /// so the switch is visible even if system notifications are unavailable.
    func announce() {
        if !panel.isVisible {
            panel.orderFrontRegardless()
        }
        scheduleAutoHide(after: 6)
    }

    // MARK: Calendar target + event name

    func dotImage(_ color: NSColor) -> NSImage {
        let image = NSImage(size: NSSize(width: 10, height: 10), flipped: false) { rect in
            color.setFill()
            NSBezierPath(ovalIn: rect.insetBy(dx: 1, dy: 1)).fill()
            return true
        }
        image.isTemplate = false
        return image
    }

    func defaultEventTitle() -> String {
        if sessionScheduleTitle.isEmpty {
            sessionScheduleTitle = scheduleNamePool.randomElement() ?? "专注 \(Prefs.focusMinutes) 分钟"
        }
        return sessionScheduleTitle
    }

    func effectiveTitle() -> String {
        let custom = Prefs.eventTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        return custom.isEmpty ? defaultEventTitle() : custom
    }

    func styledScheduleTitle(_ text: String) -> NSAttributedString {
        Huazi.styled(text, size: CGFloat(Prefs.huaziSize))
    }

    func refreshTitleField(force: Bool = false) {
        guard let field = titleField, field.currentEditor() == nil else { return }
        let text = effectiveTitle()
        if force || field.attributedStringValue.string != text {
            field.attributedStringValue = styledScheduleTitle(text)
        }
    }

    func refreshCalendarMenu() {
        guard calendarButton != nil else { return }
        let enabled = Prefs.calendarSyncEnabled
        calendarButton.isEnabled = enabled
        titleField?.isEnabled = enabled

        if !enabled {
            calendarButton.title = "已关闭"
            refreshTitleField()
            return
        }
        if !CalendarSync.shared.isAuthorized {
            calendarButton.title = "未授权"
            refreshTitleField()
            return
        }
        CalendarSync.shared.migrateLegacyCalendarName()
        let name = CalendarSync.shared.selectedCalendar?.title ?? CalendarSync.defaultCalendarName
        calendarButton.title = "\(name)"
        refreshTitleField()
    }

    @objc func showCalendarMenu() {
        guard Prefs.calendarSyncEnabled else {
            showSettings()
            return
        }
        if !CalendarSync.shared.isAuthorized {
            CalendarSync.shared.requestAccess { [weak self] _ in
                DispatchQueue.main.async {
                    self?.refreshCalendarMenu()
                    self?.showCalendarMenu()
                }
            }
            return
        }

        CalendarSync.shared.migrateLegacyCalendarName()
        let menu = NSMenu()

        if !CalendarSync.shared.hasDefaultCalendar {
            let auto = NSMenuItem(title: "\(CalendarSync.defaultCalendarName)（自动创建）",
                                  action: #selector(selectCalendarItem(_:)), keyEquivalent: "")
            auto.target = self
            auto.representedObject = CalendarTarget.autoIdentifier
            menu.addItem(auto)
            menu.addItem(.separator())
        }

        let selected = CalendarSync.shared.selectedCalendar?.calendarIdentifier
        for calendar in CalendarSync.shared.writableCalendars {
            let item = NSMenuItem(title: calendar.title,
                                  action: #selector(selectCalendarItem(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = calendar.calendarIdentifier
            if let color = calendar.color {
                item.image = dotImage(color)
            }
            item.state = calendar.calendarIdentifier == selected ? .on : .off
            menu.addItem(item)
        }

        menu.addItem(.separator())
        let settings = NSMenuItem(title: "日历设置…", action: #selector(showSettings), keyEquivalent: "")
        settings.target = self
        menu.addItem(settings)

        menu.popUp(positioning: nil,
                   at: NSPoint(x: 0, y: calendarButton.bounds.height + 6),
                   in: calendarButton)
    }

    @objc func selectCalendarItem(_ sender: NSMenuItem) {
        guard let identifier = sender.representedObject as? String else { return }
        CalendarSync.shared.select(identifier: identifier)
        refreshCalendarMenu()
    }

    func controlTextDidEndEditing(_ obj: Notification) {
        guard let field = obj.object as? NSTextField, field === titleField else { return }
        let text = field.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        if text.isEmpty {
            Prefs.d.set("", forKey: "eventTitle")
            sessionScheduleTitle = scheduleNamePool.randomElement() ?? "专注 \(Prefs.focusMinutes) 分钟"
        } else if text == defaultEventTitle() && Prefs.eventTitle.isEmpty {
            // Left untouched: keep the rolled name for this session.
        } else {
            Prefs.d.set(text, forKey: "eventTitle")
        }
        refreshTitleField(force: true)
    }

    func currentEventTitle(minutes: Int) -> String {
        let custom = Prefs.eventTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        if !custom.isEmpty { return custom }
        return sessionScheduleTitle.isEmpty ? "专注 \(minutes) 分钟" : sessionScheduleTitle
    }

    // MARK: Collapsed thumbnail

    func buildThumbnail() {
        let size = NSSize(width: 300, height: 104)
        thumbnail = Panel(contentRect: NSRect(origin: .zero, size: size),
                          styleMask: [.borderless],
                          backing: .buffered,
                          defer: false)
        thumbnail.contentMinSize = NSSize(width: 300, height: 96)
        thumbnail.contentMaxSize = NSSize(width: 300, height: 220)
        thumbnail.isFloatingPanel = true
        thumbnail.level = .floating
        thumbnail.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        thumbnail.isOpaque = false
        thumbnail.hidesOnDeactivate = false
        thumbnail.backgroundColor = .clear
        thumbnail.hasShadow = true
        thumbnail.isMovableByWindowBackground = true

        let content = GlassBackground(cornerRadius: 16)
        content.toolTip = "双击展开面板"
        thumbnail.contentView = content

        let doubleClick = NSClickGestureRecognizer(target: self, action: #selector(expandThumbnail))
        doubleClick.numberOfClicksRequired = 2
        content.addGestureRecognizer(doubleClick)

        thumbTomatoLabel = PassthroughLabel(labelWithString: "🍅")
        thumbTomatoLabel.font = .systemFont(ofSize: 15)

        thumbTimeLabel = PassthroughLabel(labelWithString: "25:00")
        thumbTimeLabel.font = .monospacedDigitSystemFont(ofSize: 18, weight: .medium)
        thumbTimeLabel.textColor = .labelColor

        thumbDetailLabel = PassthroughLabel(labelWithString: "")
        thumbDetailLabel.lineBreakMode = .byTruncatingTail
        thumbDetailLabel.alignment = .left
        thumbDetailLabel.maximumNumberOfLines = 1

        thumbQuoteLabel = MultilineTextView()
        thumbQuoteLabel.font = .systemFont(ofSize: 10.5)
        thumbQuoteLabel.textColor = .secondaryLabelColor
        thumbQuoteLabel.alignment = .left

        thumbQuoteAuthorLabel = PassthroughLabel(labelWithString: "")
        thumbQuoteAuthorLabel.font = .systemFont(ofSize: 10)
        thumbQuoteAuthorLabel.textColor = .tertiaryLabelColor
        thumbQuoteAuthorLabel.alignment = .right
        thumbQuoteAuthorLabel.lineBreakMode = .byTruncatingTail
        thumbQuoteAuthorLabel.maximumNumberOfLines = 1

        thumbPixel = PixelTomatoView()
        thumbPixel.color = NSColor.labelColor.withAlphaComponent(0.5)
        pixelTomato = thumbPixel

        thumbRing = MiniRingView()
        thumbRing.isHidden = true

        thumbRefreshButton = NSButton(image: NSImage(systemSymbolName: "arrow.clockwise", accessibilityDescription: "换一句") ?? NSImage(),
                                      target: self,
                                      action: #selector(cycleQuote))
        thumbRefreshButton.isBordered = false
        thumbRefreshButton.contentTintColor = .tertiaryLabelColor
        thumbRefreshButton.toolTip = "换一句名言"

        let views: [NSView] = [thumbTomatoLabel, thumbTimeLabel, thumbDetailLabel, thumbQuoteLabel, thumbQuoteAuthorLabel, thumbPixel, thumbRing, thumbRefreshButton]
        for view in views {
            view.translatesAutoresizingMaskIntoConstraints = true
            content.addSubview(view)
        }
        layoutThumbnail()
    }

    func layoutThumbnail() {
        guard let content = thumbnail?.contentView else { return }
        let width = content.bounds.width
        let height = content.bounds.height
        let topInset: CGFloat = 12
        let rowHeight: CGFloat = 18
        let rowY = height - topInset - rowHeight

        thumbTomatoLabel.sizeToFit()
        var tomatoFrame = thumbTomatoLabel.frame
        tomatoFrame.origin = NSPoint(x: 14, y: rowY + (rowHeight - tomatoFrame.height) / 2)
        thumbTomatoLabel.frame = tomatoFrame

        let timeFont = thumbTimeLabel.font ?? .monospacedDigitSystemFont(ofSize: 18, weight: .medium)
        let timeSize = (thumbTimeLabel.stringValue as NSString).size(withAttributes: [.font: timeFont])
        let timeX = tomatoFrame.maxX + 4
        thumbTimeLabel.frame = NSRect(x: timeX,
                                      y: rowY + (rowHeight - ceil(timeSize.height)) / 2,
                                      width: ceil(timeSize.width) + 2,
                                      height: ceil(timeSize.height))

        let pixelSize: CGFloat = 18
        let pixelX = width - 12 - pixelSize
        thumbPixel.frame = NSRect(x: pixelX, y: rowY + (rowHeight - pixelSize) / 2, width: pixelSize, height: pixelSize)

        var nameX = thumbTimeLabel.frame.maxX + 8
        if let ring = thumbRing, !ring.isHidden {
            let ringSize: CGFloat = 22
            ring.frame = NSRect(x: nameX, y: rowY + (rowHeight - ringSize) / 2, width: ringSize, height: ringSize)
            nameX = ring.frame.maxX + 8
        }
        let nameWidth = max(20, pixelX - 8 - nameX)
        thumbDetailLabel.frame = NSRect(x: nameX, y: rowY, width: nameWidth, height: rowHeight)

        let quoteWidth = width - 28
        let boundHeight = thumbQuoteLabel.measuredHeight(width: quoteWidth)
        let authorFontSize = thumbQuoteAuthorLabel.font?.pointSize ?? 10
        let authorHeight: CGFloat = ceil(authorFontSize * 1.45)
        let gap: CGFloat = 1
        let available = rowY - 8
        var quoteHeight = boundHeight
        if quoteHeight + gap + authorHeight > available {
            quoteHeight = max(14, available - gap - authorHeight)
        }
        let blockHeight = quoteHeight + gap + authorHeight
        let blockY = 8 + max(0, (available - blockHeight) / 2)

        thumbQuoteLabel.frame = NSRect(x: 14, y: blockY + authorHeight + gap, width: quoteWidth, height: quoteHeight)

        let refreshSize: CGFloat = 16
        let refreshX = width - 12 - refreshSize
        thumbRefreshButton.frame = NSRect(x: refreshX, y: blockY + (authorHeight - refreshSize) / 2, width: refreshSize, height: refreshSize)
        thumbQuoteAuthorLabel.frame = NSRect(x: 14, y: blockY, width: max(20, refreshX - 6 - 14), height: authorHeight)
        if CommandLine.arguments.contains("-debugThumb") {
            print("LAYOUT quote len=", thumbQuoteLabel.text.count, "boundH=", boundHeight, "quoteH=", quoteHeight, "quoteFrame=", thumbQuoteLabel.frame)
        }
    }

    func showThumbnail() {
        guard let thumbnail else { return }
        var frame = thumbnail.frame
        frame.origin = NSPoint(x: panel.frame.minX,
                               y: panel.frame.maxY - frame.height)
        thumbnail.setFrame(frame, display: false)
        updateThumbnail()
        thumbnail.layoutIfNeeded()
        if CommandLine.arguments.contains("-debugThumb") {
            print("THUMB content=", thumbnail.contentView?.frame ?? .zero)
            print("THUMB time=", thumbTimeLabel.frame, "detail=", thumbDetailLabel.frame, "pixel=", pixelTomato?.frame ?? .zero)
        }
        pixelTomato?.startAnimating()
        thumbnail.orderFrontRegardless()
        panel.orderOut(nil)
    }

    func hideThumbnail() {
        pixelTomato?.stopAnimating()
        thumbnail?.orderOut(nil)
    }

    func updateThumbnail() {
        guard let thumbTimeLabel else { return }

        var restActive = false
        var restRemaining = 0
        var restTotal = 0
        if case let .resting(_, end, total) = restState, !restOverride {
            restActive = true
            restRemaining = max(0, Int(end.timeIntervalSinceNow))
            restTotal = Int(total)
        }

        let style = restActive ? Prefs.thumbRestStyle : Prefs.thumbFocusStyle
        let clockMode = style == "clock"

        if clockMode {
            let formatter = DateFormatter()
            formatter.dateFormat = "HH:mm"
            thumbTimeLabel.stringValue = formatter.string(from: Date())
            thumbRing.isHidden = true
        } else {
            thumbTimeLabel.stringValue = thumbnailTimeText(restActive ? restRemaining : remaining)
            thumbRing.isHidden = true
        }
        thumbTimeLabel.alphaValue = (restActive || running) ? 1 : 0.5

        thumbTomatoLabel.stringValue = restActive ? "☕️" : "🍅"
        if restActive {
            thumbDetailLabel.stringValue = "休息"
            thumbDetailLabel.font = .systemFont(ofSize: 15, weight: .medium)
            thumbDetailLabel.alignment = .left
        } else {
            thumbDetailLabel.attributedStringValue = thumbnailTitle(effectiveTitle())
            thumbDetailLabel.alignment = .left
        }

        thumbQuoteLabel.text = quoteLineText()
        thumbQuoteLabel.font = quoteFont()
        thumbQuoteAuthorLabel.font = quoteAuthorFont()
        thumbQuoteAuthorLabel.stringValue = quoteAuthorText()
        resizeThumbnailIfNeeded()
        layoutThumbnail()
    }

    func thumbnailContentHeight() -> CGFloat {
        let quoteHeight = max(14, thumbQuoteLabel.measuredHeight(width: 272))
        let authorSize = thumbQuoteAuthorLabel.font?.pointSize ?? 10
        let authorHeight = ceil(authorSize * 1.45)
        let needed = 12 + 18 + 5 + quoteHeight + 2 + authorHeight + 8
        return max(96, min(220, ceil(needed)))
    }

    func resizeThumbnailIfNeeded() {
        guard let thumbnail else { return }
        let height = thumbnailContentHeight()
        guard abs(thumbnail.frame.height - height) > 0.5 else { return }
        let top = thumbnail.frame.maxY
        var frame = thumbnail.frame
        frame.size.height = height
        frame.origin.y = top - height
        thumbnail.setFrame(frame, display: false)
    }

    func quoteFont() -> NSFont {
        let size = CGFloat(Prefs.quoteSize)
        if Prefs.quoteFamily.isEmpty {
            return Huazi.font(size: size)
        }
        return Huazi.font(size: size, familyID: Prefs.quoteFamily)
    }

    func quoteAuthorFont() -> NSFont {
        let size = max(8, CGFloat(Prefs.quoteSize) - 1)
        if Prefs.quoteFamily.isEmpty {
            return Huazi.font(size: size)
        }
        return Huazi.font(size: size, familyID: Prefs.quoteFamily)
    }

    func quoteLineText() -> String {
        guard !dailyQuoteText.isEmpty else { return "「今天也要好好专注」" }
        return "「\(dailyQuoteText)」"
    }

    func quoteAuthorText() -> String {
        guard !dailyQuoteAuthor.isEmpty else { return "" }
        return "—— \(dailyQuoteAuthor)"
    }

    func refreshDailyQuote() {
        let today = Self.dayKey(Date())
        if Prefs.quoteDate == today, !Prefs.quoteText.isEmpty {
            dailyQuoteText = Prefs.quoteText
            dailyQuoteAuthor = Prefs.quoteAuthor
            return
        }
        fetchDailyQuote()
    }

    static func dayKey(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMdd"
        formatter.locale = Locale(identifier: "en_US_POSIX")
        return formatter.string(from: date)
    }

    static func dayOfYear() -> Int {
        Calendar.current.ordinality(of: .day, in: .year, for: Date()) ?? 1
    }

    func fetchDailyQuote() {
        guard !quoteRequestInFlight else { return }
        quoteRequestInFlight = true
        guard let url = URL(string: "https://www.douban.com/club/guomaimai/timeline") else {
            quoteRequestInFlight = false
            useFallbackQuote()
            return
        }
        var request = URLRequest(url: url)
        request.setValue("Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0 Safari/537.36",
                         forHTTPHeaderField: "User-Agent")
        URLSession.shared.dataTask(with: request) { [weak self] data, _, _ in
            guard let self else { return }
            let quotes = data.flatMap { String(data: $0, encoding: .utf8) }.map(Self.parseTimelineQuotes) ?? []
            DispatchQueue.main.async {
                guard !quotes.isEmpty else {
                    self.quoteRequestInFlight = false
                    self.useFallbackQuote()
                    return
                }
                self.quotePool = quotes
                self.quoteIndex = Self.dayOfYear() % quotes.count
                let quote = quotes[self.quoteIndex]
                self.fetchDoubanAuthor(for: quote) { author in
                    self.quoteRequestInFlight = false
                    if let author, !author.isEmpty {
                        self.quoteSourceKind = "douban"
                        self.quoteAuthorSource = "豆瓣图书搜索"
                        self.dailyQuoteText = quote
                        self.dailyQuoteAuthor = author
                        self.saveDailyQuote()
                    } else {
                        self.useFallbackQuote()
                    }
                }
            }
        }.resume()
    }

    static func parseTimelineQuotes(_ page: String) -> [String] {
        let pattern = "果麦日签</a>#\\s*(.*?)</p>"
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.dotMatchesLineSeparators]) else { return [] }
        let range = NSRange(page.startIndex..., in: page)
        return regex.matches(in: page, options: [], range: range).compactMap { match in
            guard let textRange = Range(match.range(at: 1), in: page) else { return nil }
            let raw = String(page[textRange])
            let stripped = raw.replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
            return Self.decodeEntities(stripped).trimmingCharacters(in: .whitespacesAndNewlines)
        }
    }

    static func decodeEntities(_ text: String) -> String {
        var result = text
        let map = ["&amp;": "&", "&lt;": "<", "&gt;": ">", "&quot;": "\"", "&#39;": "'", "&nbsp;": " "]
        for (key, value) in map {
            result = result.replacingOccurrences(of: key, with: value)
        }
        return result
    }

    func fetchDoubanAuthor(for quote: String, completion: @escaping (String?) -> Void) {
        fetchDoubanAuthor(for: quote, lengths: [24, 18, 12], completion: completion)
    }

    private func fetchDoubanAuthor(for quote: String, lengths: [Int], completion: @escaping (String?) -> Void) {
        guard let length = lengths.first else {
            completion(nil)
            return
        }
        let prefix = String(quote.prefix(length))
        guard let encoded = prefix.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
              let url = URL(string: "https://book.douban.com/subject_search?search_text=\(encoded)&cat=1001") else {
            completion(nil)
            return
        }
        var request = URLRequest(url: url)
        request.setValue("Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0 Safari/537.36",
                         forHTTPHeaderField: "User-Agent")
        request.setValue("https://book.douban.com/", forHTTPHeaderField: "Referer")
        URLSession.shared.dataTask(with: request) { [weak self] data, _, _ in
            guard let self else { return }
            var author: String?
            if let data, let page = String(data: data, encoding: .utf8) {
                author = Self.parseSearchAuthor(page)
            }
            if let author {
                DispatchQueue.main.async { completion(author) }
            } else {
                self.fetchDoubanAuthor(for: quote, lengths: Array(lengths.dropFirst()), completion: completion)
            }
        }.resume()
    }

    static func parseSearchAuthor(_ page: String) -> String? {
        let pattern = "window\\.__DATA__\\s*=\\s*(\\{.*?\\});"
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.dotMatchesLineSeparators]),
              let match = regex.firstMatch(in: page, options: [], range: NSRange(page.startIndex..., in: page)),
              let dataRange = Range(match.range(at: 1), in: page),
              let data = String(page[dataRange]).data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let items = json["items"] as? [[String: Any]],
              let first = items.first,
              let abstract = first["abstract"] as? String else { return nil }
        let author = abstract.components(separatedBy: "/").first?
            .replacingOccurrences(of: "\\[[^\\]]*\\]\\s*", with: "", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard let author, !author.isEmpty else { return nil }
        return author
    }

    @objc func cycleQuote() {
        let curated: [(String, String)] = [
            ("生活不是等待暴风雨过去，而是学会在雨中跳舞。", "维维安·格林"),
            ("我们都在阴沟里，但仍有人仰望星空。", "奥斯卡·王尔德"),
            ("人生如逆旅，我亦是行人。", "苏轼"),
            ("所有的坚持，都是因为热爱。", "汪曾祺"),
            ("你要做一个不动声色的大人了。", "村上春树"),
            ("愿中国青年都摆脱冷气，只是向上走。", "鲁迅"),
            ("世界以痛吻我，要我报之以歌。", "泰戈尔"),
            ("慢慢来，比较快。", "木心"),
            ("认识你自己。", "苏格拉底"),
            ("纵有疾风起，人生不言弃。", "保罗·瓦雷里"),
        ]

        guard quotePool.count > 1 else {
            let pick = curated.randomElement() ?? curated[0]
            quoteSourceKind = "fallback"
            quoteAuthorSource = "内置名句"
            dailyQuoteText = pick.0
            dailyQuoteAuthor = pick.1
            saveDailyQuote()
            fetchDailyQuote()
            return
        }

        var next = quoteIndex
        while next == quoteIndex && quotePool.count > 1 {
            next = Int.random(in: 0..<quotePool.count)
        }
        quoteIndex = next
        let quote = quotePool[next]
        quoteSourceKind = "douban"
        quoteAuthorSource = "豆瓣图书搜索"
        dailyQuoteText = quote
        dailyQuoteAuthor = ""
        updateThumbnail()

        fetchDoubanAuthor(for: quote) { [weak self] author in
            guard let self else { return }
            if let author, !author.isEmpty {
                self.quoteAuthorSource = "豆瓣图书搜索"
                self.dailyQuoteAuthor = author
            } else {
                self.quoteAuthorSource = "未找到作者"
                self.dailyQuoteAuthor = "佚名"
            }
            self.saveDailyQuote()
        }
    }

    func saveDailyQuote() {
        Prefs.d.set(dailyQuoteText, forKey: "quoteText")
        Prefs.d.set(dailyQuoteAuthor, forKey: "quoteAuthor")
        Prefs.d.set(Self.dayKey(Date()), forKey: "quoteDate")
        recordQuoteHistory()
        updateThumbnail()
    }

    func quoteLogFilePath() -> String {
        let raw = Prefs.quoteLogPath.trimmingCharacters(in: .whitespacesAndNewlines)
        if raw.isEmpty {
            return (NSHomeDirectory() as NSString)
                .appendingPathComponent("Library/Application Support/番茄钟/名言记录.jsonl")
        }
        return (raw as NSString).expandingTildeInPath
    }

    func recordQuoteHistory() {
        guard !dailyQuoteText.isEmpty else { return }
        let path = quoteLogFilePath()
        let directory = (path as NSString).deletingLastPathComponent
        do {
            try FileManager.default.createDirectory(atPath: directory, withIntermediateDirectories: true)
        } catch {
            if CommandLine.arguments.contains("-testQuoteLog") { print("QUOTE LOG mkdir failed:", error) }
        }

        let formatter = ISO8601DateFormatter()
        formatter.timeZone = .current
        formatter.formatOptions = [.withInternetDateTime]

        let isDouban = quoteSourceKind == "douban"
        var authorURL = ""
        if isDouban, let encoded = String(dailyQuoteText.prefix(18)).addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) {
            authorURL = "https://book.douban.com/subject_search?search_text=\(encoded)&cat=1001"
        }
        let record: [String: Any] = [
            "time": formatter.string(from: Date()),
            "text": dailyQuoteText,
            "author": dailyQuoteAuthor,
            "source": isDouban ? "豆瓣·果麦日签" : "内置名句",
            "sourceURL": isDouban ? "https://www.douban.com/club/guomaimai/timeline" : "",
            "authorSource": quoteAuthorSource,
            "authorURL": authorURL,
        ]
        guard let data = try? JSONSerialization.data(withJSONObject: record, options: [.sortedKeys]),
              let line = String(data: data, encoding: .utf8) else { return }
        let payload = (line + "\n").data(using: .utf8) ?? Data()
        if let handle = FileHandle(forWritingAtPath: path) {
            handle.seekToEndOfFile()
            handle.write(payload)
            handle.closeFile()
        } else {
            do {
                try payload.write(to: URL(fileURLWithPath: path))
            } catch {
                if CommandLine.arguments.contains("-testQuoteLog") { print("QUOTE LOG write failed:", error) }
            }
        }
    }

    func startQuoteAutoRefresh() {
        quoteTimer?.invalidate()
        quoteTimer = nil
        guard Prefs.quoteAutoRefresh else { return }
        let interval = TimeInterval(max(1, Prefs.quoteRefreshMinutes) * 60)
        let timer = Timer(timeInterval: interval, repeats: true) { [weak self] _ in
            self?.cycleQuote()
        }
        RunLoop.main.add(timer, forMode: .common)
        quoteTimer = timer
    }

    func useFallbackQuote() {
        quoteSourceKind = "fallback"
        quoteAuthorSource = "内置名句"
        let fallback: [(String, String)] = [
            ("生活不是等待暴风雨过去，而是学会在雨中跳舞。", "维维安·格林"),
            ("我们都在阴沟里，但仍有人仰望星空。", "奥斯卡·王尔德"),
            ("人生如逆旅，我亦是行人。", "苏轼"),
            ("所有的坚持，都是因为热爱。", "汪曾祺"),
            ("你要做一个不动声色的大人了。", "村上春树"),
            ("愿中国青年都摆脱冷气，只是向上走。", "鲁迅"),
            ("世界以痛吻我，要我报之以歌。", "泰戈尔"),
            ("慢慢来，比较快。", "木心"),
            ("凡事需多听但少言，聆听他人之意见，但保留自己之判断。", "莎士比亚"),
            ("认识你自己。", "苏格拉底"),
            ("人生的意义不在于活得长，而在于活得好。", "塞内加"),
            ("不要因为走得太远，忘记我们为什么出发。", "纪伯伦"),
            ("所有的日子都去吧，我期待明天。", "海子"),
            ("真正的勇敢，是认清生活的真相后依然热爱生活。", "罗曼·罗兰"),
            ("我们一路奋战，不是为了改变世界，而是为了不让世界改变我们。", "岩井俊二"),
            ("你生而有翼，为何竟愿一生匍匐前行。", "鲁米"),
            ("愿你有前进一寸的勇气，亦有后退一尺的从容。", "汪国真"),
            ("纵有疾风起，人生不言弃。", "保罗·瓦雷里"),
            ("人是为了活着本身而活着，而不是为了活着之外的任何事物而活着。", "余华"),
        ]
        let pick = fallback[Self.dayOfYear() % fallback.count]
        dailyQuoteText = pick.0
        dailyQuoteAuthor = pick.1
        saveDailyQuote()
    }

    func thumbnailTitle(_ text: String) -> NSAttributedString {
        let size = min(CGFloat(Prefs.huaziSize), 16)
        let styled = NSMutableAttributedString(attributedString: Huazi.styled(text, size: size))
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = .left
        styled.addAttribute(.paragraphStyle, value: paragraph, range: NSRange(location: 0, length: styled.length))
        return styled
    }

    func thumbnailTimeText(_ seconds: Int) -> String {
        guard !Prefs.thumbnailSeconds else { return formatted(seconds) }
        let minutes = Int((Double(max(0, seconds)) / 60).rounded(.up))
        return "\(minutes) 分"
    }

    // MARK: Debug: synthetic double click

    func simulateDoubleClick(on window: NSWindow, at point: NSPoint) {
        let timestamp = ProcessInfo.processInfo.systemUptime
        func event(_ type: NSEvent.EventType, clicks: Int) -> NSEvent? {
            NSEvent.mouseEvent(with: type,
                               location: point,
                               modifierFlags: [],
                               timestamp: timestamp,
                               windowNumber: window.windowNumber,
                               context: nil,
                               eventNumber: 0,
                               clickCount: clicks,
                               pressure: 1)
        }
        for clicks in [1, 2] {
            if let down = event(.leftMouseDown, clicks: clicks) { window.sendEvent(down) }
            if let up = event(.leftMouseUp, clicks: clicks) { window.sendEvent(up) }
        }
    }

    func runDoubleClickTest() {
        guard running else {
            print("TEST: not running, abort")
            return
        }
        showThumbnail()
        print("TEST: thumbnail=", thumbnail.isVisible, "panel=", panel.isVisible)

        expandThumbnail()
        print("TEST: after expand panel=", panel.isVisible, "thumbnail=", thumbnail.isVisible)

        // The tail of the same double-click must not collapse the panel again.
        collapseOnDoubleClick()
        print("TEST: immediate collapse ignored -> panel=", panel.isVisible, "thumbnail=", thumbnail.isVisible)

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) {
            self.collapseOnDoubleClick()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                print("TEST: after delayed collapse panel=", self.panel.isVisible, "thumbnail=", self.thumbnail.isVisible)
            }
        }
    }

    @objc func collapseOnDoubleClick() {
        // Ignore the tail of the double-click that just expanded the panel.
        guard Date().timeIntervalSince(lastExpandTime) > 0.5 else { return }
        if Prefs.thumbnailMode {
            showThumbnail()
        } else {
            hidePanel()
        }
    }

    @objc func expandThumbnail() {
        lastExpandTime = Date()
        var frame = panel.frame
        frame.size.height = 404
        frame.origin = NSPoint(x: thumbnail.frame.minX,
                               y: thumbnail.frame.maxY - frame.height)
        if let screen = panel.screen ?? NSScreen.main {
            let visible = screen.visibleFrame
            if frame.minY < visible.minY { frame.origin.y = visible.minY }
            if frame.maxY > visible.maxY { frame.origin.y = visible.maxY - frame.height }
            if frame.minX < visible.minX { frame.origin.x = visible.minX }
            if frame.maxX > visible.maxX { frame.origin.x = visible.maxX - frame.width }
        }
        hideThumbnail()
        panel.setFrame(frame, display: true)
        panel.contentView?.needsLayout = true
        panel.contentView?.layoutSubtreeIfNeeded()
        presentPanel(activating: true)
    }

    func collapsePanel() {
        autoHideTimer?.invalidate()
        autoHideTimer = nil
        pointerInside = false
        if Prefs.thumbnailMode && Prefs.autoCollapse {
            showThumbnail()
        } else {
            panel.orderOut(nil)
        }
    }

    @objc func toggleThumbnailMode() {
        Prefs.d.set(!Prefs.thumbnailMode, forKey: "thumbnailMode")
        if !Prefs.thumbnailMode {
            hideThumbnail()
            presentPanel(activating: true)
        }
    }

    // MARK: Session persistence & rest schedule

    func clockString(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: date)
    }

    /// Restores a session that was running/paused before the app quit.
    func bootstrapSession() {
        restState = evaluateRestState(at: Date())

        if restState.isResting {
            restOverride = false
            if let saved = loadSession() {
                phase = saved.phase
                totalSeconds = max(1, saved.total)
                remaining = min(max(0, saved.remaining), totalSeconds)
            } else {
                phase = .focus
                totalSeconds = durationSeconds(for: .focus)
                remaining = totalSeconds
            }
            running = false
            refresh()
            return
        }

        if let saved = loadSession() {
            phase = saved.phase
            totalSeconds = max(1, saved.total)
            var restoredRemaining = max(0, saved.remaining)

            if saved.running {
                let elapsed = max(0, Date().timeIntervalSince1970 - saved.savedAt)
                let consumed = min(elapsed, Double(restoredRemaining))
                if saved.phase == .focus {
                    creditFocusSeconds(Int(consumed.rounded()))
                }
                restoredRemaining = max(0, restoredRemaining - Int(consumed.rounded()))
            }

            if saved.running && restoredRemaining <= 0 {
                // The session finished while the app was closed.
                recordCompletion()
                if saved.phase == .focus {
                    CalendarSync.shared.logFocus(start: Date().addingTimeInterval(-Double(totalSeconds)),
                                                 end: Date(),
                                                 minutes: max(1, totalSeconds / 60),
                                                 title: currentEventTitle(minutes: max(1, totalSeconds / 60)))
                }
                begin(phase: nextPhase(afterCompleting: saved.phase), autostart: false)
                return
            }

            remaining = restoredRemaining
            running = saved.running
            updateMood()
            refresh()
            return
        }

        begin(phase: .focus, autostart: true)
    }

    func loadSession() -> (phase: Phase, total: Int, remaining: Int, running: Bool, savedAt: Double)? {
        guard let raw = Prefs.d.string(forKey: "sessionPhase"),
              let savedPhase = Phase(rawValue: raw),
              Prefs.d.object(forKey: "sessionSavedAt") != nil else {
            return nil
        }
        return (savedPhase,
                Prefs.d.integer(forKey: "sessionTotal"),
                Prefs.d.integer(forKey: "sessionRemaining"),
                Prefs.d.bool(forKey: "sessionRunning"),
                Prefs.d.double(forKey: "sessionSavedAt"))
    }

    func nextPhase(afterCompleting completed: Phase) -> Phase {
        guard completed == .focus else { return .focus }
        let count = completedToday()
        return count % Prefs.cycles == 0 ? .long : .short
    }

    func creditFocusSeconds(_ seconds: Int) {
        guard seconds > 0 else { return }
        var map = Prefs.focusSeconds
        map[todayKey(), default: 0] += seconds
        Prefs.focusSeconds = map
    }

    func handleRestEntry() {
        running = false
        Prefs.saveSession(phase: phase, total: totalSeconds, remaining: remaining, running: false)
        playRestChime()
        if case let .resting(label, end, _) = restState {
            notify(title: "🌙 进入\(label)", body: "休息到 \(clockString(end))，先放下键盘吧")
        }
        refresh()
        presentPanel(activating: false)
    }

    func playRestChime() {
        guard Prefs.soundEnabled else { return }
        if let sound = NSSound(contentsOfFile: "/System/Library/Sounds/Submarine.aiff", byReference: true) {
            sound.play()
        } else {
            NSSound.beep()
        }
    }

    @objc func ignoreRest() {
        restOverride = true
        begin(phase: .focus, autostart: true)
        announce()
    }

    @objc func showSettings() {
        if settingsWindow == nil {
            let window = SettingsWindow()
            window.onSave = { [weak self] in self?.applySettings() }
            window.onLiveChange = { [weak self] in self?.refresh() }
            settingsWindow = window
        }
        guard let window = settingsWindow else { return }
        window.loadValues()
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
    }

    func applySettings() {
        startQuoteAutoRefresh()
        restState = evaluateRestState(at: Date())
        if !running {
            totalSeconds = durationSeconds(for: phase)
            remaining = min(max(0, remaining), totalSeconds)
            Prefs.saveSession(phase: phase, total: totalSeconds, remaining: remaining, running: false)
        }
        refresh()
        refreshCalendarMenu()
        refreshStatsIfVisible()
    }

    func applicationWillTerminate(_ notification: Notification) {
        Prefs.saveSession(phase: phase, total: totalSeconds, remaining: remaining, running: running)
    }

    // MARK: Actions

    @objc func toggleRun() {
        if remaining <= 0 {
            begin(phase: phase, autostart: true)
            return
        }
        running.toggle()
        Prefs.saveSession(phase: phase, total: totalSeconds, remaining: remaining, running: running)
        refresh()
    }

    @objc func resetCurrent() {
        remaining = totalSeconds
        running = false
        Prefs.saveSession(phase: phase, total: totalSeconds, remaining: remaining, running: running)
        refresh()
    }

    @objc func skipPhase() {
        if phase == .focus {
            let count = completedToday()
            let next: Phase = (count + 1) % Prefs.cycles == 0 ? .long : .short
            begin(phase: next, autostart: true)
        } else {
            begin(phase: .focus, autostart: true)
        }
    }

    @objc func applyPreset(_ sender: NSMenuItem) {
        guard sender.tag >= 0, sender.tag < presets.count else { return }
        let preset = presets[sender.tag]
        Prefs.d.set(preset.focus, forKey: "focusMinutes")
        Prefs.d.set(preset.short, forKey: "shortMinutes")
        Prefs.d.set(preset.long, forKey: "longMinutes")
        begin(phase: .focus, autostart: false)
    }

    @objc func toggleSound() {
        Prefs.d.set(!Prefs.soundEnabled, forKey: "soundEnabled")
    }

    // MARK: Status item

    func buildStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        guard let button = statusItem.button else { return }
        button.image = NSImage(systemSymbolName: "timer", accessibilityDescription: "番茄钟")
        button.imagePosition = .imageLeading
        button.imageScaling = .scaleProportionallyDown
        button.target = self
        button.action = #selector(statusClicked)
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        refreshStatusTitle()
    }

    @objc func statusClicked() {
        if NSApp.currentEvent?.type == .rightMouseUp {
            showContextMenu()
            return
        }
        if thumbnail?.isVisible == true {
            expandThumbnail()
            return
        }
        if panel.isVisible {
            hidePanel()
        } else {
            showPanel()
        }
    }

    func showContextMenu() {
        statusItem.menu = buildMenu()
        statusItem.button?.performClick(nil)
        statusItem.menu = nil
    }

    func buildMenu() -> NSMenu {
        let menu = NSMenu()

        let today = todayStats()
        let goal = max(1, Prefs.cycles * Prefs.focusMinutes * 60)
        let rate = today.focus > 0 ? Int((Double(today.completed) / Double(today.focus) * 100).rounded()) : 0
        let todayView = TodayMenuView(
            title: "今日 \(today.count) 个番茄钟",
            subtitle: "专注 \(humanDuration(today.focus)) · 完成率 \(rate)%",
            fraction: CGFloat(today.completed + today.partial) / CGFloat(goal))
        let todayItem = NSMenuItem()
        todayItem.view = todayView
        menu.addItem(todayItem)

        let stateTitle: String
        if case let .resting(label, end, _) = restState, !restOverride {
            stateTitle = "🌙 \(label) · 到 \(clockString(end)) 结束"
        } else {
            stateTitle = "\(phase.title) · 还剩 \(formatted(remaining))\(running ? "" : "（已暂停）")"
        }
        let state = NSMenuItem(title: stateTitle, action: nil, keyEquivalent: "")
        state.isEnabled = false
        menu.addItem(state)

        let show = NSMenuItem(title: "显示窗口", action: #selector(showPanel), keyEquivalent: "")
        show.target = self
        menu.addItem(show)

        let stats = NSMenuItem(title: "热力图与统计…", action: #selector(showStats), keyEquivalent: "t")
        stats.target = self
        menu.addItem(stats)

        let settings = NSMenuItem(title: "设置…", action: #selector(showSettings), keyEquivalent: ",")
        settings.target = self
        menu.addItem(settings)

        let thumbnailItem = NSMenuItem(title: "显示缩略图", action: #selector(toggleThumbnailMode), keyEquivalent: "")
        thumbnailItem.target = self
        thumbnailItem.state = Prefs.thumbnailMode ? .on : .off
        menu.addItem(thumbnailItem)

        if case let .resting(label, _, _) = restState, !restOverride {
            let ignore = NSMenuItem(title: "忽略本次\(label)，开始专注", action: #selector(ignoreRest), keyEquivalent: "")
            ignore.target = self
            menu.addItem(ignore)
        }

        menu.addItem(.separator())

        let toggle = NSMenuItem(title: running ? "暂停" : "开始", action: #selector(toggleRun), keyEquivalent: "")
        toggle.target = self
        menu.addItem(toggle)

        let reset = NSMenuItem(title: "重置本轮", action: #selector(resetCurrent), keyEquivalent: "")
        reset.target = self
        menu.addItem(reset)

        let skip = NSMenuItem(title: "跳过本轮", action: #selector(skipPhase), keyEquivalent: "")
        skip.target = self
        menu.addItem(skip)

        menu.addItem(.separator())

        let presetItem = NSMenuItem(title: "时长预设", action: nil, keyEquivalent: "")
        let presetMenu = NSMenu()
        for (index, preset) in presets.enumerated() {
            let item = NSMenuItem(title: preset.name, action: #selector(applyPreset(_:)), keyEquivalent: "")
            item.target = self
            item.tag = index
            let matches = Prefs.focusMinutes == preset.focus && Prefs.shortMinutes == preset.short
                && Prefs.longMinutes == preset.long
            item.state = matches ? .on : .off
            presetMenu.addItem(item)
        }
        presetItem.submenu = presetMenu
        menu.addItem(presetItem)

        let sound = NSMenuItem(title: "完成提示音", action: #selector(toggleSound), keyEquivalent: "")
        sound.target = self
        sound.state = Prefs.soundEnabled ? .on : .off
        menu.addItem(sound)

        menu.addItem(.separator())

        let test = NSMenuItem(title: "发送测试通知", action: #selector(sendTestNotification), keyEquivalent: "")
        test.target = self
        menu.addItem(test)

        switch notificationStatus {
        case .authorized, .provisional, .ephemeral:
            let granted = NSMenuItem(title: "系统通知：已开启", action: nil, keyEquivalent: "")
            granted.isEnabled = false
            menu.addItem(granted)
        case .denied:
            let denied = NSMenuItem(title: "系统通知：已关闭（点此开启）", action: #selector(openNotificationSettings), keyEquivalent: "")
            denied.target = self
            menu.addItem(denied)
        default:
            let pending = NSMenuItem(title: "系统通知：点击申请权限", action: #selector(requestNotificationsNow), keyEquivalent: "")
            pending.target = self
            menu.addItem(pending)
        }

        menu.addItem(.separator())

        let quit = NSMenuItem(title: "退出番茄钟", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        menu.addItem(quit)

        return menu
    }

    func refreshStatusTitle() {
        guard let button = statusItem?.button else { return }
        var icon = running ? phase.emoji : "⏸"
        var value = formatted(remaining)
        if case let .resting(_, end, _) = restState, !restOverride {
            icon = "🌙"
            value = formatted(max(0, Int(end.timeIntervalSinceNow)))
        }
        let text = "\(icon) \(value)"
        button.attributedTitle = NSAttributedString(string: text, attributes: [
            .font: NSFont.monospacedDigitSystemFont(ofSize: 12, weight: .medium),
            .foregroundColor: NSColor.labelColor,
        ])
    }

    // MARK: Panel

    func buildPanel() {
        let size = NSSize(width: 300, height: 404)
        panel = Panel(contentRect: NSRect(origin: .zero, size: size),
                      styleMask: [.borderless],
                      backing: .buffered,
                      defer: false)
        panel.isFloatingPanel = true
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        panel.hidesOnDeactivate = false
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.isMovableByWindowBackground = true
        panel.delegate = self
        panel.onSpace = { [weak self] in self?.toggleRun() }

        let content = GlassBackground(cornerRadius: 28)
        let collapseGesture = NSClickGestureRecognizer(target: self, action: #selector(collapseOnDoubleClick))
        collapseGesture.numberOfClicksRequired = 2
        content.addGestureRecognizer(collapseGesture)
        content.onHover = { [weak self] inside in
            guard let self else { return }
            self.pointerInside = inside
            if inside {
                self.autoHideTimer?.invalidate()
            } else if self.panel.isVisible {
                self.scheduleAutoHide(after: 4)
            }
        }
        panel.contentView = content

        moodLabel = PassthroughLabel(labelWithString: "")
        moodLabel.font = .systemFont(ofSize: 12, weight: .regular)
        moodLabel.textColor = .tertiaryLabelColor
        moodLabel.alignment = .right
        moodLabel.lineBreakMode = .byTruncatingTail

        ringView = RingView()

        timeLabel = PassthroughLabel(labelWithString: "25:00")
        timeLabel.font = .monospacedDigitSystemFont(ofSize: 52, weight: .medium)
        timeLabel.textColor = .labelColor
        timeLabel.alignment = .center

        todayBar = TodayBarView()

        tomatoSolid = NSTextField(labelWithString: "")
        tomatoSolid.font = .systemFont(ofSize: 14)

        tomatoGhost = NSTextField(labelWithString: "")
        tomatoGhost.font = .systemFont(ofSize: 14)
        tomatoGhost.alphaValue = 0.22

        tomatoExtra = NSTextField(labelWithString: "")
        tomatoExtra.font = .systemFont(ofSize: 11, weight: .medium)
        tomatoExtra.textColor = .tertiaryLabelColor

        let tomatoRow = NSStackView(views: [tomatoSolid, tomatoGhost, tomatoExtra])
        tomatoRow.orientation = .horizontal
        tomatoRow.spacing = 2
        tomatoRow.alignment = .centerY

        calendarButton = FirstMouseButton(title: "工作日", target: self, action: #selector(showCalendarMenu))
        calendarButton.isBordered = false
        calendarButton.font = .systemFont(ofSize: 13, weight: .semibold)
        calendarButton.setButtonType(.momentaryChange)
        calendarButton.setContentHuggingPriority(.required, for: .horizontal)
        calendarButton.lineBreakMode = .byTruncatingTail
        calendarButton.widthAnchor.constraint(lessThanOrEqualToConstant: 190).isActive = true
        calendarButton.toolTip = "选择写入的日历"

        titleField = NSTextField()
        titleField.font = .systemFont(ofSize: 10.5)
        titleField.textColor = .tertiaryLabelColor
        titleField.isBordered = false
        titleField.isBezeled = false
        titleField.drawsBackground = false
        titleField.focusRingType = .none
        titleField.allowsEditingTextAttributes = true
        titleField.importsGraphics = false
        titleField.delegate = self
        titleField.lineBreakMode = .byTruncatingTail
        titleField.alignment = .center
        titleField.attributedStringValue = styledScheduleTitle(effectiveTitle())
        titleField.setContentHuggingPriority(.defaultLow, for: .horizontal)
        titleField.toolTip = "本次日程名称，点击修改"
        titleField.widthAnchor.constraint(equalToConstant: 260).isActive = true

        let scheduleRow = NSStackView(views: [titleField])
        scheduleRow.orientation = .vertical
        scheduleRow.spacing = 2
        scheduleRow.alignment = .centerX
        scheduleRow.distribution = .fill

        primaryButton = makeGlassButton(title: "暂停", target: self, action: #selector(toggleRun), keyEquivalent: "\r")
        resetButton = makeGlassButton(title: "重置", target: self, action: #selector(resetCurrent))
        skipButton = makeGlassButton(title: "跳过", target: self, action: #selector(skipPhase))

        primaryButton.widthAnchor.constraint(equalToConstant: 104).isActive = true
        resetButton.widthAnchor.constraint(equalToConstant: 58).isActive = true
        skipButton.widthAnchor.constraint(equalToConstant: 58).isActive = true

        let buttons = NSStackView(views: [primaryButton, resetButton, skipButton])
        buttons.orientation = .horizontal
        buttons.spacing = 6
        buttons.distribution = .fill
        buttons.alignment = .centerY

        let caption = NSTextField(labelWithString: "Esc 收起")
        caption.font = .systemFont(ofSize: 11, weight: .regular)
        caption.textColor = .tertiaryLabelColor

        let statsButton = FirstMouseButton(title: "热力图 ›", target: self, action: #selector(showStats))
        statsButton.isBordered = false
        statsButton.font = .systemFont(ofSize: 11, weight: .medium)
        statsButton.contentTintColor = .secondaryLabelColor

        for view in [calendarButton, moodLabel, ringView, timeLabel, todayBar, tomatoRow, scheduleRow, buttons, caption, statsButton] {
            view!.translatesAutoresizingMaskIntoConstraints = false
            content.addSubview(view!)
        }

        NSLayoutConstraint.activate([
            calendarButton.topAnchor.constraint(equalTo: content.topAnchor, constant: 20),
            calendarButton.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 20),

            moodLabel.centerYAnchor.constraint(equalTo: calendarButton.centerYAnchor),
            moodLabel.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -20),
            moodLabel.widthAnchor.constraint(equalToConstant: 110),

            ringView.topAnchor.constraint(equalTo: scheduleRow.bottomAnchor, constant: 10),
            ringView.centerXAnchor.constraint(equalTo: content.centerXAnchor),
            ringView.widthAnchor.constraint(equalToConstant: 200),
            ringView.heightAnchor.constraint(equalToConstant: 200),

            timeLabel.centerXAnchor.constraint(equalTo: ringView.centerXAnchor),
            timeLabel.centerYAnchor.constraint(equalTo: ringView.centerYAnchor),

            todayBar.topAnchor.constraint(equalTo: ringView.bottomAnchor, constant: 14),
            todayBar.centerXAnchor.constraint(equalTo: content.centerXAnchor),
            todayBar.widthAnchor.constraint(equalToConstant: 232),
            todayBar.heightAnchor.constraint(equalToConstant: 6),

            tomatoRow.topAnchor.constraint(equalTo: todayBar.bottomAnchor, constant: 8),
            tomatoRow.centerXAnchor.constraint(equalTo: content.centerXAnchor),
            tomatoRow.heightAnchor.constraint(equalToConstant: 20),

            scheduleRow.topAnchor.constraint(equalTo: calendarButton.bottomAnchor, constant: 8),
            scheduleRow.centerXAnchor.constraint(equalTo: content.centerXAnchor),

            buttons.topAnchor.constraint(equalTo: tomatoRow.bottomAnchor, constant: 18),
            buttons.centerXAnchor.constraint(equalTo: content.centerXAnchor),
            buttons.widthAnchor.constraint(equalToConstant: 232),
            buttons.heightAnchor.constraint(equalToConstant: 30),

            caption.topAnchor.constraint(equalTo: buttons.bottomAnchor, constant: 12),
            caption.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 20),

            statsButton.centerYAnchor.constraint(equalTo: caption.centerYAnchor),
            statsButton.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -20),
        ])

        panel.initialFirstResponder = nil

        let restored = panel.setFrameUsingName("PomodoroPanel")
        panel.setFrameAutosaveName("PomodoroPanel")
        if restored {
            var frame = panel.frame
            if frame.size.height != size.height || frame.size.width != size.width {
                frame.size = size
                panel.setFrame(frame, display: false)
            }
        } else {
            centerPanel()
        }

        refresh()
    }

    func centerPanel() {
        guard let screen = NSScreen.main else { return }
        let visible = screen.visibleFrame
        let size = panel.frame.size
        panel.setFrameOrigin(NSPoint(x: visible.midX - size.width / 2,
                                     y: visible.midY - size.height / 2 + 60))
    }

    @objc func showPanel() {
        presentPanel(activating: true)
    }

    func presentPanel(activating: Bool) {
        hideThumbnail()
        updateMood()
        if activating {
            NSApp.activate(ignoringOtherApps: true)
            panel.makeKeyAndOrderFront(nil)
        } else {
            // Spotlight launches must not steal keyboard focus (space would pause the timer).
            panel.orderFrontRegardless()
        }
        refresh()
        refreshCalendarMenu()
        panel.makeFirstResponder(nil)
        if !pointerInside {
            scheduleAutoHide(after: 8)
        }
    }

    func hidePanel() {
        autoHideTimer?.invalidate()
        autoHideTimer = nil
        pointerInside = false
        panel.orderOut(nil)
    }

    func scheduleAutoHide(after seconds: TimeInterval) {
        autoHideTimer?.invalidate()
        let timer = Timer(timeInterval: seconds, repeats: false) { [weak self] _ in
            self?.collapsePanel()
        }
        RunLoop.main.add(timer, forMode: .common)
        autoHideTimer = timer
    }

    // MARK: Stats + heatmap

    func computeStats() -> PomodoroStats {
        let calendar = Calendar(identifier: .gregorian)
        let history = Prefs.history
        let focusMap = Prefs.focusSeconds
        let completedMap = Prefs.completedSeconds
        let today = calendar.startOfDay(for: Date())
        let todayKey = Prefs.key(for: today)
        var stats = PomodoroStats()

        func estimatedCompleted(for day: String) -> Int {
            (history[day] ?? 0) * 25 * 60
        }
        func focusSeconds(for day: String) -> Int {
            if let value = focusMap[day] { return value }
            if let value = completedMap[day] { return value }
            return estimatedCompleted(for: day)
        }
        func completedSeconds(for day: String) -> Int {
            if let value = completedMap[day] { return value }
            if let value = focusMap[day] { return min(value, estimatedCompleted(for: day)) }
            return estimatedCompleted(for: day)
        }

        stats.today = history[todayKey] ?? 0
        stats.total = history.values.reduce(0, +)

        let weekday = calendar.component(.weekday, from: today)
        let mondayOffset = (weekday + 5) % 7
        if let monday = calendar.date(byAdding: .day, value: -mondayOffset, to: today) {
            for offset in 0..<7 {
                guard let day = calendar.date(byAdding: .day, value: offset, to: monday) else { continue }
                let key = Prefs.key(for: day)
                stats.week += history[key] ?? 0
                stats.weekFocus += focusSeconds(for: key)
            }
        }

        stats.todayCompleted = completedSeconds(for: todayKey)
        stats.todayFocus = focusSeconds(for: todayKey)
        stats.todayPartial = max(0, stats.todayFocus - stats.todayCompleted)

        let days = Set(history.keys).union(focusMap.keys).union(completedMap.keys)
        stats.totalFocus = days.reduce(0) { $0 + focusSeconds(for: $1) }
        stats.totalCompleted = days.reduce(0) { $0 + completedSeconds(for: $1) }
        stats.activeDays = days.filter { (history[$0] ?? 0) > 0 || focusSeconds(for: $0) > 0 }.count
        stats.avgPerDay = stats.activeDays > 0 ? stats.totalFocus / stats.activeDays : 0
        stats.completionRate = stats.totalFocus > 0 ? min(1, max(0, Double(stats.totalCompleted) / Double(stats.totalFocus))) : 0

        var cursor = today
        if (history[todayKey] ?? 0) == 0,
           let yesterday = calendar.date(byAdding: .day, value: -1, to: today) {
            cursor = yesterday
        }
        while (history[Prefs.key(for: cursor)] ?? 0) > 0 && stats.streak < 3650 {
            stats.streak += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: cursor) else { break }
            cursor = previous
        }

        let formatter = Prefs.keyFormatter
        let sortedDates = history.compactMap { key, value -> Date? in
            guard value > 0, let date = formatter.date(from: key) else { return nil }
            return calendar.startOfDay(for: date)
        }.sorted()

        var longest = 0
        var run = 0
        var previousDate: Date?
        for date in sortedDates {
            if let previousDate,
               let next = calendar.date(byAdding: .day, value: 1, to: previousDate),
               next == date {
                run += 1
            } else {
                run = 1
            }
            longest = max(longest, run)
            previousDate = date
        }
        stats.longestStreak = longest

        return stats
    }

    @objc func showStats() {
        hidePanel()
        if statsWindow == nil {
            statsWindow = StatsWindow()
        }
        guard let window = statsWindow else { return }
        window.update(history: Prefs.history, stats: computeStats())
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
    }

    func refreshStatsIfVisible() {
        guard let window = statsWindow, window.isVisible else { return }
        window.update(history: Prefs.history, stats: computeStats())
    }

    // MARK: Rendering

    func applyTimeLabel(_ text: String) {
        timeLabel.stringValue = text
        let maxWidth: CGFloat = 178
        var size: CGFloat = 52
        while size > 22 {
            let font = NSFont.monospacedDigitSystemFont(ofSize: size, weight: .medium)
            let width = (text as NSString).size(withAttributes: [.font: font]).width
            if width <= maxWidth { break }
            size -= 2
        }
        timeLabel.font = NSFont.monospacedDigitSystemFont(ofSize: size, weight: .medium)
    }

    func refresh() {
        if case let .resting(label, end, total) = restState, !restOverride {
            renderRest(label: label, end: end, total: total)
            return
        }

        primaryButton.isEnabled = true
        resetButton.isEnabled = true
        skipButton.isEnabled = true

        applyTimeLabel(formatted(remaining))
        timeLabel.alphaValue = running ? 1 : 0.5
        ringView.progress = totalSeconds > 0 ? CGFloat(remaining) / CGFloat(totalSeconds) : 0
        ringView.color = phase.accent
        ringView.dimmed = !running
        primaryButton.title = running ? "暂停" : (remaining < totalSeconds ? "继续" : "开始")
        primaryButton.bezelColor = phase.accent

        updateTodayRow()
        refreshTitleField()
        updateThumbnail()
        refreshStatusTitle()
    }

    func renderRest(label: String, end: Date, total: TimeInterval) {
        let restRemaining = max(0, Int(end.timeIntervalSinceNow))
        applyTimeLabel(formatted(restRemaining))
        timeLabel.alphaValue = 0.8
        if !restMoods.contains(moodLabel.stringValue) {
            moodLabel.stringValue = restMoods.randomElement() ?? "(－_－) zzZ"
        }
        ringView.progress = total > 0 ? CGFloat(min(1, Double(restRemaining) / total)) : 0
        ringView.color = NSColor(srgbRed: 0.36, green: 0.44, blue: 0.78, alpha: 1)
        ringView.dimmed = true

        primaryButton.title = "休息中"
        primaryButton.isEnabled = false
        primaryButton.bezelColor = nil
        resetButton.isEnabled = false
        skipButton.isEnabled = false

        updateTodayRow()
        refreshTitleField()
        updateThumbnail()
        refreshStatusTitle()
    }

    func updateTodayRow() {
        let today = todayStats()
        let goal = max(1, Prefs.cycles * Prefs.focusMinutes * 60)
        todayBar.accent = Phase.focus.accent
        todayBar.segments = Prefs.cycles
        todayBar.completedFraction = CGFloat(today.completed) / CGFloat(goal)
        todayBar.partialFraction = CGFloat(today.partial) / CGFloat(goal)

        let maxVisible = 12
        let solidCount = min(today.count, maxVisible)
        let target = max(Prefs.cycles, today.count)
        let ghostCount = min(max(0, target - solidCount), maxVisible - solidCount)
        let overflow = max(0, today.count - maxVisible)

        tomatoSolid.stringValue = String(repeating: "🍅", count: solidCount)
        tomatoGhost.stringValue = String(repeating: "🍅", count: ghostCount)
        tomatoGhost.alphaValue = 0.22
        tomatoExtra.stringValue = overflow > 0 ? "+" + String(overflow) : ""

        let detail = today.count == 0
            ? "今天还没有完成番茄钟，目标 \(Prefs.cycles) 个"
            : "今天已完成 \(today.count) 个番茄钟"
        tomatoSolid.toolTip = detail
        tomatoGhost.toolTip = detail
    }

    func formatted(_ seconds: Int) -> String {
        let s = max(0, seconds)
        let hours = s / 3600
        let minutes = (s % 3600) / 60
        let secs = s % 60
        return hours > 0 ? String(format: "%d:%02d:%02d", hours, minutes, secs)
                         : String(format: "%02d:%02d", minutes, secs)
    }

    // MARK: Completion tracking

    func todayKey() -> String { Prefs.key(for: Date()) }

    /// Older builds stored a single day counter; fold it into the heatmap history.
    func migrateHistoryIfNeeded() {
        var history = Prefs.history
        if history.isEmpty {
            let legacyDate = Prefs.d.string(forKey: "completedDate") ?? ""
            let legacyCount = Prefs.d.integer(forKey: "completedToday")
            if !legacyDate.isEmpty && legacyCount > 0 {
                history[legacyDate] = legacyCount
                Prefs.history = history
            }
        }
    }

    func completedToday() -> Int { Prefs.history[todayKey()] ?? 0 }

    func recordFocusSecond() {
        var map = Prefs.focusSeconds
        map[todayKey(), default: 0] += 1
        Prefs.focusSeconds = map
    }

    func recordCompletion() {
        let key = todayKey()
        var history = Prefs.history
        history[key, default: 0] += 1
        Prefs.history = history

        var completed = Prefs.completedSeconds
        completed[key, default: 0] += totalSeconds
        Prefs.completedSeconds = completed
    }

    /// Today's counts and time, including focus time that never became a full pomodoro.
    func todayStats() -> (count: Int, focus: Int, completed: Int, partial: Int) {
        let key = todayKey()
        let count = Prefs.history[key] ?? 0
        let completedMap = Prefs.completedSeconds
        let focusMap = Prefs.focusSeconds
        let completed = completedMap[key] ?? (count * 25 * 60)
        let focus = focusMap[key] ?? completed
        return (count, focus, completed, max(0, focus - completed))
    }

    // MARK: Sound + notifications

    func playChime() {
        guard Prefs.soundEnabled else { return }
        let path = "/System/Library/Sounds/Glass.aiff"
        if let sound = NSSound(contentsOfFile: path, byReference: true) {
            sound.play()
        } else {
            NSSound.beep()
        }
    }

    func requestNotificationPermission() {
        let center = UNUserNotificationCenter.current()
        center.delegate = self
        center.getNotificationSettings { [weak self] settings in
            self?.updateNotificationStatus(settings.authorizationStatus)
            guard settings.authorizationStatus == .notDetermined else { return }
            center.requestAuthorization(options: [.alert, .sound]) { granted, error in
                if let error {
                    NSLog("Pomodoro: notification authorization error %@", String(describing: error))
                }
                self?.updateNotificationStatus(granted ? .authorized : .denied)
            }
        }
    }

    @objc func sendTestNotification() {
        notify(title: "🍅 番茄钟通知测试", body: "看到这条横幅，说明系统通知已经正常开启")
    }

    @objc func requestNotificationsNow() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { granted, error in
            if let error {
                NSLog("Pomodoro: notification authorization error %@", String(describing: error))
            }
            self.updateNotificationStatus(granted ? .authorized : .denied)
        }
    }

    func updateNotificationStatus(_ status: UNAuthorizationStatus) {
        DispatchQueue.main.async {
            self.notificationStatus = status
            Prefs.d.set(status.rawValue, forKey: "notificationStatusRaw")
        }
    }

    @objc func openNotificationSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.Notifications-Settings.extension?id=com.kelsonz.pomodoro.timer") {
            NSWorkspace.shared.open(url)
        }
    }

    func notify(title: String, body: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request, withCompletionHandler: nil)
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .list])
    }
}

// MARK: - Entry point

setbuf(stdout, nil)
let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.run()
