import Cocoa
import EventKit

// MARK: - Rest schedule

struct RestWindow {
    let start: Int   // minutes from midnight
    let end: Int     // minutes from midnight, may be smaller (overnight)

    func contains(_ minutes: Int) -> Bool {
        guard start != end else { return true }
        if start < end {
            return minutes >= start && minutes < end
        }
        return minutes >= start || minutes < end
    }

    var duration: TimeInterval {
        let span = (end - start + 24 * 60) % (24 * 60)
        return TimeInterval(max(1, span) * 60)
    }

    func endDate(from now: Date, calendar: Calendar = .current) -> Date {
        let startOfDay = calendar.startOfDay(for: now)
        guard var end = calendar.date(byAdding: .minute, value: end, to: startOfDay) else { return now }
        if end <= now {
            end = calendar.date(byAdding: .day, value: 1, to: end) ?? end
        }
        return end
    }
}

enum RestState {
    case none
    case resting(label: String, end: Date, total: TimeInterval)

    var isResting: Bool {
        if case .none = self { return false }
        return true
    }

    func remaining(from now: Date) -> TimeInterval {
        switch self {
        case .none: return 0
        case let .resting(_, end, _): return max(0, end.timeIntervalSince(now))
        }
    }
}

func parseRestWindows(_ text: String) -> [RestWindow] {
    var windows: [RestWindow] = []
    for line in text.split(whereSeparator: { $0 == "\n" || $0 == "," || $0 == ";" }) {
        let parts = line.split(separator: "-")
        guard parts.count == 2 else { continue }
        let startParts = parts[0].trimmingCharacters(in: .whitespaces).split(separator: ":")
        let endParts = parts[1].trimmingCharacters(in: .whitespaces).split(separator: ":")
        guard startParts.count == 2, endParts.count == 2,
              let sh = Int(startParts[0]), let sm = Int(startParts[1]),
              let eh = Int(endParts[0]), let em = Int(endParts[1]) else { continue }
        windows.append(RestWindow(start: sh * 60 + sm, end: eh * 60 + em))
    }
    return windows
}

func evaluateRestState(at date: Date) -> RestState {
    let calendar = Calendar.current
    let comps = calendar.dateComponents([.hour, .minute, .weekday], from: date)
    let minutes = (comps.hour ?? 0) * 60 + (comps.minute ?? 0)
    let key = Prefs.key(for: date)

    if Prefs.holidays.contains(key) {
        let end = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: date)) ?? date
        return .resting(label: "节假日", end: end, total: max(60, end.timeIntervalSince(date)))
    }

    if Prefs.restOnWeekends, let weekday = comps.weekday, weekday == 1 || weekday == 7 {
        let end = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: date)) ?? date
        return .resting(label: "周末", end: end, total: max(60, end.timeIntervalSince(date)))
    }

    for window in Prefs.restWindows where window.contains(minutes) {
        let end = window.endDate(from: date)
        let total = max(60, end.timeIntervalSince(date))
        return .resting(label: "休息时段", end: end, total: total)
    }
    return .none
}

// MARK: - Calendar sync

enum CalendarTarget {
    /// Virtual choice: create/reuse the «🍅 番茄钟» calendar on first write.
    static let autoIdentifier = "__auto__"
}

final class CalendarSync {
    static let shared = CalendarSync()
    static let defaultCalendarName = "🍅 番茄钟"
    static let legacyCalendarName = "番茄钟"

    private let store = EKEventStore()

    var isAuthorized: Bool {
        let status = EKEventStore.authorizationStatus(for: .event)
        if #available(macOS 14.0, *) {
            return status == .fullAccess || status == .writeOnly
        }
        return status == .authorized
    }

    var statusText: String {
        let status = EKEventStore.authorizationStatus(for: .event)
        if #available(macOS 14.0, *) {
            switch status {
            case .notDetermined: return "未授权"
            case .denied: return "已拒绝（去系统设置开启）"
            case .restricted: return "受系统限制"
            case .fullAccess: return "已授权"
            case .writeOnly: return "仅写入权限"
            @unknown default: return "未知"
            }
        }
        switch status {
        case .notDetermined: return "未授权"
        case .denied: return "已拒绝（去系统设置开启）"
        case .restricted: return "受系统限制"
        case .authorized: return "已授权"
        default: return "未知"
        }
    }

    func requestAccess(completion: ((Bool) -> Void)? = nil) {
        if #available(macOS 14.0, *) {
            store.requestFullAccessToEvents { granted, error in
                if let error {
                    NSLog("Pomodoro calendar: %@", String(describing: error))
                }
                DispatchQueue.main.async { completion?(granted) }
            }
        } else {
            store.requestAccess(to: .event) { granted, error in
                if let error {
                    NSLog("Pomodoro calendar: %@", String(describing: error))
                }
                DispatchQueue.main.async { completion?(granted) }
            }
        }
    }

    // MARK: Calendars

    var writableCalendars: [EKCalendar] {
        guard isAuthorized else { return [] }
        return store.calendars(for: .event)
            .filter { $0.allowsContentModifications }
            .sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
    }

    var hasDefaultCalendar: Bool {
        writableCalendars.contains { $0.title == Self.defaultCalendarName }
    }

    func calendar(withIdentifier identifier: String?) -> EKCalendar? {
        guard let identifier, identifier != CalendarTarget.autoIdentifier else { return nil }
        return writableCalendars.first { $0.calendarIdentifier == identifier }
    }

    var selectedCalendar: EKCalendar? {
        if let calendar = calendar(withIdentifier: Prefs.d.string(forKey: "calendarIdentifier")) {
            return calendar
        }
        return writableCalendars.first {
            $0.title == Self.defaultCalendarName || $0.title == Self.legacyCalendarName
        }
    }

    var selectedIdentifier: String {
        Prefs.d.string(forKey: "calendarIdentifier") ?? CalendarTarget.autoIdentifier
    }

    func select(identifier: String) {
        Prefs.d.set(identifier, forKey: "calendarIdentifier")
    }

    var targetDescription: String {
        if let calendar = selectedCalendar {
            return "\(calendar.title)（\(calendar.source.title)）"
        }
        return "\(Self.defaultCalendarName)（自动创建）"
    }

    /// Older versions created a calendar called «番茄钟»; rename it to the new default name.
    func migrateLegacyCalendarName() {
        guard isAuthorized else { return }
        let calendars = store.calendars(for: .event)
        guard !calendars.contains(where: { $0.title == Self.defaultCalendarName }),
              let legacy = calendars.first(where: { $0.title == Self.legacyCalendarName && $0.allowsContentModifications }) else {
            return
        }
        legacy.title = Self.defaultCalendarName
        try? store.saveCalendar(legacy, commit: true)
    }

    // MARK: Writing

    /// Writes a finished pomodoro into the selected (or default) calendar.
    func logFocus(start: Date, end: Date, minutes: Int, title: String? = nil) {
        guard Prefs.calendarSyncEnabled, isAuthorized else { return }

        let event = EKEvent(eventStore: store)
        let custom = (title ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        event.title = custom.isEmpty ? "🍅 专注 \(minutes) 分钟" : custom
        event.startDate = start
        event.endDate = end
        event.notes = "由番茄钟自动记录"

        if let calendar = resolvedCalendar() {
            event.calendar = calendar
        }
        do {
            try store.save(event, span: .thisEvent)
        } catch {
            NSLog("Pomodoro calendar save failed: %@", String(describing: error))
        }
    }

    private func resolvedCalendar() -> EKCalendar? {
        selectedCalendar ?? ensureDefaultCalendar()
    }

    private func ensureDefaultCalendar() -> EKCalendar? {
        let calendars = store.calendars(for: .event)
        if let existing = calendars.first(where: { $0.title == Self.defaultCalendarName && $0.allowsContentModifications }) {
            return existing
        }

        let fallback = store.defaultCalendarForNewEvents
            ?? calendars.first(where: { $0.allowsContentModifications })

        guard let source = preferredSource(calendars: calendars, fallback: fallback) else {
            return fallback
        }

        let calendar = EKCalendar(for: .event, eventStore: store)
        calendar.title = Self.defaultCalendarName
        calendar.source = source
        calendar.color = pickColor(existing: calendars)
        do {
            try store.saveCalendar(calendar, commit: true)
            select(identifier: calendar.calendarIdentifier)
            return calendar
        } catch {
            NSLog("Pomodoro calendar create failed: %@", String(describing: error))
            return fallback
        }
    }

    private func preferredSource(calendars: [EKCalendar], fallback: EKCalendar?) -> EKSource? {
        if let source = fallback?.source {
            return source
        }
        let writable = calendars.filter { $0.allowsContentModifications }
        let grouped = Dictionary(grouping: writable) { calendar in
            "\(calendar.source.sourceType.rawValue)-\(calendar.source.title)"
        }
        return grouped.max { $0.value.count < $1.value.count }?.value.first?.source
    }

    /// Picks the first colour from the macOS calendar palette that no existing
    /// calendar is using yet, so the new calendar looks native next to them.
    private func pickColor(existing calendars: [EKCalendar]) -> NSColor {
        let used = calendars.compactMap { $0.color }
        let palette: [NSColor] = [
            NSColor(srgbRed: 0.91, green: 0.30, blue: 0.25, alpha: 1), // 番茄红
            NSColor(srgbRed: 0.95, green: 0.55, blue: 0.18, alpha: 1), // 橙
            NSColor(srgbRed: 0.87, green: 0.36, blue: 0.56, alpha: 1), // 粉
            NSColor(srgbRed: 0.48, green: 0.36, blue: 0.78, alpha: 1), // 紫
            NSColor(srgbRed: 0.20, green: 0.55, blue: 0.78, alpha: 1), // 蓝
            NSColor(srgbRed: 0.24, green: 0.62, blue: 0.46, alpha: 1), // 绿
            NSColor(srgbRed: 0.62, green: 0.48, blue: 0.32, alpha: 1), // 棕
        ]
        for candidate in palette where used.allSatisfy({ colorDistance(candidate, $0) > 0.18 }) {
            return candidate
        }
        return palette.first ?? .systemRed
    }

    private func colorDistance(_ lhs: NSColor, _ rhs: NSColor) -> CGFloat {
        guard let a = lhs.usingColorSpace(.sRGB), let b = rhs.usingColorSpace(.sRGB) else { return 1 }
        let dr = a.redComponent - b.redComponent
        let dg = a.greenComponent - b.greenComponent
        let db = a.blueComponent - b.blueComponent
        return (dr * dr + dg * dg + db * db).squareRoot()
    }
}

// MARK: - Settings window

final class SettingsWindow: NSPanel {
    var onSave: (() -> Void)?

    private let focusField = SettingsWindow.numberField()
    private let shortField = SettingsWindow.numberField()
    private let longField = SettingsWindow.numberField()
    private let windowsField = SettingsWindow.textField()
    private let holidaysField = SettingsWindow.textField()
    private let weekendCheck = NSButton(checkboxWithTitle: "周末全天休息", target: nil, action: nil)
    private let calendarCheck = NSButton(checkboxWithTitle: "完成的番茄钟写入日历", target: nil, action: nil)
    private let calendarStatus = NSTextField(labelWithString: "")

    private let fontPopup = NSPopUpButton(frame: .zero, pullsDown: false)
    private let sizeSlider = NSSlider()
    private let sizeValue = NSTextField(labelWithString: "")
    private let preview = NSTextField(labelWithString: "")
    private let quoteLogField = SettingsWindow.textField()
    private let autoRefreshCheck = NSButton(checkboxWithTitle: "自动刷新名言", target: nil, action: nil)
    private let refreshPopup = NSPopUpButton(frame: .zero, pullsDown: false)
    private let focusStylePopup = NSPopUpButton(frame: .zero, pullsDown: false)
    private let restStylePopup = NSPopUpButton(frame: .zero, pullsDown: false)
    private let quoteFontPopup = NSPopUpButton(frame: .zero, pullsDown: false)
    private let quoteSizeSlider = NSSlider()
    private let quoteSizeValue = NSTextField(labelWithString: "")
    private let thumbnailSecondsCheck = NSButton(checkboxWithTitle: "缩略图显示秒", target: nil, action: nil)
    private let autoCollapseCheck = NSButton(checkboxWithTitle: "开始后自动收为缩略图", target: nil, action: nil)

    var onLiveChange: (() -> Void)?

    private static let size = NSSize(width: 520, height: 780)

    init() {
        super.init(contentRect: NSRect(origin: .zero, size: SettingsWindow.size),
                   styleMask: [.titled, .closable, .fullSizeContentView],
                   backing: .buffered,
                   defer: false)
        title = "设置"
        titleVisibility = .hidden
        titlebarAppearsTransparent = true
        backgroundColor = .clear
        isOpaque = false
        hasShadow = true
        isReleasedWhenClosed = false
        isMovableByWindowBackground = true
        center()

        let width = SettingsWindow.size.width
        let height = SettingsWindow.size.height

        let content = GlassBackground(cornerRadius: 24)
        content.frame = NSRect(x: 0, y: 0, width: width, height: height)
        contentView = content

        let heading = NSTextField(labelWithString: "设置")
        heading.font = .systemFont(ofSize: 18, weight: .semibold)
        heading.frame = NSRect(x: 24, y: height - 56, width: 200, height: 24)

        let durationTitle = sectionLabel("时长")
        durationTitle.frame = NSRect(x: 24, y: height - 94, width: 200, height: 16)

        let focusLabel = rowLabel("专注")
        focusLabel.frame = NSRect(x: 24, y: height - 122, width: 40, height: 18)
        focusField.frame = NSRect(x: 66, y: height - 126, width: 50, height: 22)
        let focusUnit = rowLabel("分钟")
        focusUnit.frame = NSRect(x: 120, y: height - 122, width: 30, height: 18)

        let shortLabel = rowLabel("短休息")
        shortLabel.frame = NSRect(x: 170, y: height - 122, width: 48, height: 18)
        shortField.frame = NSRect(x: 218, y: height - 126, width: 50, height: 22)
        let shortUnit = rowLabel("分钟")
        shortUnit.frame = NSRect(x: 272, y: height - 122, width: 30, height: 18)

        let longLabel = rowLabel("长休息")
        longLabel.frame = NSRect(x: 322, y: height - 122, width: 48, height: 18)
        longField.frame = NSRect(x: 370, y: height - 126, width: 50, height: 22)
        let longUnit = rowLabel("分钟")
        longUnit.frame = NSRect(x: 424, y: height - 122, width: 30, height: 18)

        let huaziTitle = sectionLabel("日程名")
        huaziTitle.frame = NSRect(x: 24, y: height - 166, width: 200, height: 16)

        let fontLabel = rowLabel("字体")
        fontLabel.frame = NSRect(x: 24, y: height - 196, width: 30, height: 18)
        fontPopup.frame = NSRect(x: 58, y: height - 200, width: 170, height: 24)
        fontPopup.target = self
        fontPopup.action = #selector(huaziChanged)

        let sizeLabel = rowLabel("字号")
        sizeLabel.frame = NSRect(x: 244, y: height - 196, width: 30, height: 18)
        sizeSlider.frame = NSRect(x: 278, y: height - 202, width: 150, height: 20)
        sizeSlider.target = self
        sizeSlider.action = #selector(huaziChanged)
        sizeSlider.minValue = 11
        sizeSlider.maxValue = 22
        sizeSlider.numberOfTickMarks = 12
        sizeSlider.allowsTickMarkValuesOnly = true

        sizeValue.font = .monospacedDigitSystemFont(ofSize: 11, weight: .regular)
        sizeValue.textColor = .secondaryLabelColor
        sizeValue.frame = NSRect(x: 436, y: height - 198, width: 30, height: 16)

        preview.font = .systemFont(ofSize: 12)
        preview.alignment = .center
        preview.frame = NSRect(x: 24, y: height - 252, width: 472, height: 36)

        let quoteLabel = rowLabel("名言")
        quoteLabel.frame = NSRect(x: 24, y: height - 296, width: 30, height: 18)
        quoteFontPopup.frame = NSRect(x: 58, y: height - 300, width: 150, height: 24)
        quoteFontPopup.target = self
        quoteFontPopup.action = #selector(quoteStyleChanged)

        let quoteSizeLabel = rowLabel("字号")
        quoteSizeLabel.frame = NSRect(x: 220, y: height - 296, width: 30, height: 18)
        quoteSizeSlider.frame = NSRect(x: 254, y: height - 302, width: 130, height: 20)
        quoteSizeSlider.target = self
        quoteSizeSlider.action = #selector(quoteStyleChanged)
        quoteSizeSlider.minValue = 8
        quoteSizeSlider.maxValue = 18
        quoteSizeSlider.numberOfTickMarks = 11
        quoteSizeSlider.allowsTickMarkValuesOnly = true

        quoteSizeValue.font = .monospacedDigitSystemFont(ofSize: 11, weight: .regular)
        quoteSizeValue.textColor = .secondaryLabelColor
        quoteSizeValue.frame = NSRect(x: 392, y: height - 298, width: 30, height: 16)

        let focusStyleLabel = rowLabel("番茄钟")
        focusStyleLabel.frame = NSRect(x: 24, y: height - 458, width: 48, height: 18)
        focusStylePopup.frame = NSRect(x: 74, y: height - 462, width: 110, height: 24)
        focusStylePopup.target = self
        focusStylePopup.action = #selector(thumbStyleChanged)

        let restStyleLabel = rowLabel("休息")
        restStyleLabel.frame = NSRect(x: 200, y: height - 458, width: 30, height: 18)
        restStylePopup.frame = NSRect(x: 234, y: height - 462, width: 110, height: 24)
        restStylePopup.target = self
        restStylePopup.action = #selector(thumbStyleChanged)

        let logLabel = rowLabel("保存到")
        logLabel.frame = NSRect(x: 24, y: height - 330, width: 48, height: 18)
        quoteLogField.frame = NSRect(x: 74, y: height - 334, width: 340, height: 22)
        quoteLogField.placeholderString = "~/Library/Application Support/番茄钟/名言记录.jsonl"

        let logButton = makeGlassButton(title: "选择…", target: self, action: #selector(chooseQuoteLogFolder))
        logButton.controlSize = .regular
        logButton.frame = NSRect(x: 420, y: height - 336, width: 64, height: 24)

        autoRefreshCheck.frame = NSRect(x: 24, y: height - 366, width: 130, height: 20)
        autoRefreshCheck.target = self
        autoRefreshCheck.action = #selector(quoteAutoRefreshChanged)

        let intervalLabel = rowLabel("间隔")
        intervalLabel.frame = NSRect(x: 168, y: height - 362, width: 30, height: 18)
        refreshPopup.frame = NSRect(x: 202, y: height - 366, width: 100, height: 24)
        refreshPopup.target = self
        refreshPopup.action = #selector(quoteAutoRefreshChanged)

        thumbnailSecondsCheck.frame = NSRect(x: 24, y: height - 424, width: 130, height: 20)
        thumbnailSecondsCheck.target = self
        thumbnailSecondsCheck.action = #selector(thumbnailSecondsChanged)

        autoCollapseCheck.frame = NSRect(x: 168, y: height - 424, width: 240, height: 20)
        autoCollapseCheck.target = self
        autoCollapseCheck.action = #selector(autoCollapseChanged)

        let restTitle = sectionLabel("硬性休息")
        restTitle.frame = NSRect(x: 24, y: height - 510, width: 200, height: 16)

        let windowsLabel = rowLabel("休息时段")
        windowsLabel.frame = NSRect(x: 24, y: height - 538, width: 70, height: 18)
        windowsField.frame = NSRect(x: 100, y: height - 541, width: 396, height: 22)
        windowsField.placeholderString = "12:00-13:30, 22:30-07:00"

        weekendCheck.frame = NSRect(x: 24, y: height - 568, width: 180, height: 20)

        let holidaysLabel = rowLabel("节假日")
        holidaysLabel.frame = NSRect(x: 24, y: height - 600, width: 70, height: 18)
        holidaysField.frame = NSRect(x: 100, y: height - 603, width: 396, height: 22)
        holidaysField.placeholderString = "2026-01-01, 2026-02-17"

        let hint = NSTextField(labelWithString: "时段格式 HH:mm-HH:mm；节假日格式 yyyy-MM-dd，多项用逗号分隔")
        hint.font = .systemFont(ofSize: 10.5)
        hint.textColor = .tertiaryLabelColor
        hint.frame = NSRect(x: 100, y: height - 624, width: 396, height: 14)

        let calendarTitle = sectionLabel("日历")
        calendarTitle.frame = NSRect(x: 24, y: height - 660, width: 200, height: 16)

        calendarCheck.frame = NSRect(x: 24, y: height - 688, width: 260, height: 20)

        let authButton = makeGlassButton(title: "请求权限", target: self, action: #selector(requestCalendar))
        authButton.controlSize = .regular
        authButton.frame = NSRect(x: 24, y: height - 720, width: 92, height: 24)

        calendarStatus.font = .systemFont(ofSize: 11)
        calendarStatus.textColor = .secondaryLabelColor
        calendarStatus.frame = NSRect(x: 128, y: height - 716, width: 360, height: 16)

        let cancel = makeGlassButton(title: "取消", target: self, action: #selector(cancel))
        cancel.controlSize = .regular
        cancel.frame = NSRect(x: width - 172, y: 20, width: 62, height: 26)

        let save = makeGlassButton(title: "保存", target: self, action: #selector(save))
        save.controlSize = .regular
        save.bezelColor = Phase.focus.accent
        save.frame = NSRect(x: width - 100, y: 20, width: 76, height: 26)

        let views: [NSView] = [heading, durationTitle, focusLabel, focusField, focusUnit,
                               shortLabel, shortField, shortUnit, longLabel, longField, longUnit,
                               huaziTitle, fontLabel, fontPopup, sizeLabel, sizeSlider, sizeValue, preview,
                               quoteLabel, quoteFontPopup, quoteSizeLabel, quoteSizeSlider, quoteSizeValue,
                               focusStyleLabel, focusStylePopup, restStyleLabel, restStylePopup,
                               logLabel, quoteLogField, logButton,
                               autoRefreshCheck, intervalLabel, refreshPopup,
                               thumbnailSecondsCheck, autoCollapseCheck,
                               restTitle, windowsLabel, windowsField, weekendCheck,
                               holidaysLabel, holidaysField, hint,
                               calendarTitle, calendarCheck, authButton, calendarStatus,
                               cancel, save]
        for view in views {
            content.addSubview(view)
        }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    private static func textField() -> NSTextField {
        let field = NSTextField()
        field.font = .systemFont(ofSize: 12)
        field.isEditable = true
        field.isBezeled = true
        field.bezelStyle = .roundedBezel
        return field
    }

    private static func numberField() -> NSTextField {
        let field = textField()
        field.alignment = .center
        return field
    }

    private func sectionLabel(_ text: String) -> NSTextField {
        let label = NSTextField(labelWithString: text)
        label.font = .systemFont(ofSize: 13, weight: .semibold)
        label.textColor = .secondaryLabelColor
        return label
    }

    private func rowLabel(_ text: String) -> NSTextField {
        let label = NSTextField(labelWithString: text)
        label.font = .systemFont(ofSize: 12)
        label.textColor = .labelColor
        return label
    }

    func loadValues() {
        fontPopup.removeAllItems()
        for family in Huazi.families() {
            fontPopup.addItem(withTitle: family.title)
            fontPopup.lastItem?.representedObject = family.id
        }
        if let index = fontPopup.itemArray.firstIndex(where: { ($0.representedObject as? String) == Prefs.huaziFamily }) {
            fontPopup.selectItem(at: index)
        }

        thumbnailSecondsCheck.state = Prefs.thumbnailSeconds ? .on : .off
        autoCollapseCheck.state = Prefs.autoCollapse ? .on : .off
        autoCollapseCheck.isEnabled = Prefs.thumbnailMode
        autoCollapseCheck.toolTip = Prefs.thumbnailMode ? nil : "先在菜单栏开启「显示缩略图」"
        quoteFontPopup.removeAllItems()
        for family in Huazi.families() {
            quoteFontPopup.addItem(withTitle: family.title)
            quoteFontPopup.lastItem?.representedObject = family.id
        }
        let selectedQuoteFamily = Prefs.quoteFamily.isEmpty ? Prefs.huaziFamily : Prefs.quoteFamily
        if let index = quoteFontPopup.itemArray.firstIndex(where: { ($0.representedObject as? String) == selectedQuoteFamily }) {
            quoteFontPopup.selectItem(at: index)
        }
        for popup in [focusStylePopup, restStylePopup] {
            popup.removeAllItems()
            for (title, value) in [("倒计时", "countdown"), ("当前时间", "clock")] {
                popup.addItem(withTitle: title)
                popup.lastItem?.representedObject = value
            }
        }
        focusStylePopup.selectItem(at: focusStylePopup.itemArray.firstIndex(where: { ($0.representedObject as? String) == Prefs.thumbFocusStyle }) ?? 0)
        restStylePopup.selectItem(at: restStylePopup.itemArray.firstIndex(where: { ($0.representedObject as? String) == Prefs.thumbRestStyle }) ?? 1)

        quoteLogField.stringValue = Prefs.quoteLogPath
        autoRefreshCheck.state = Prefs.quoteAutoRefresh ? .on : .off
        refreshPopup.removeAllItems()
        for minutes in [5, 10, 15, 30, 60] {
            refreshPopup.addItem(withTitle: "\(minutes) 分钟")
            refreshPopup.lastItem?.representedObject = minutes
        }
        let stored = Prefs.quoteRefreshMinutes
        refreshPopup.selectItem(at: refreshPopup.itemArray.firstIndex(where: { ($0.representedObject as? Int) == stored }) ?? 2)
        quoteSizeSlider.doubleValue = Double(Prefs.quoteSize)
        quoteSizeValue.stringValue = "\(Prefs.quoteSize)"

        sizeSlider.doubleValue = Double(Prefs.huaziSize)
        sizeValue.stringValue = "\(Prefs.huaziSize)"
        updatePreview()

        focusField.stringValue = String(Prefs.focusMinutes)
        shortField.stringValue = String(Prefs.shortMinutes)
        longField.stringValue = String(Prefs.longMinutes)
        windowsField.stringValue = Prefs.restWindowsText
        holidaysField.stringValue = Prefs.holidayDatesText
        weekendCheck.state = Prefs.restOnWeekends ? .on : .off
        calendarCheck.state = Prefs.calendarSyncEnabled ? .on : .off
        calendarStatus.stringValue = "\(CalendarSync.shared.statusText) · \(CalendarSync.shared.targetDescription)"
    }

    @objc private func huaziChanged() {
        if let id = fontPopup.selectedItem?.representedObject as? String {
            Prefs.d.set(id, forKey: "huaziFamily")
        }
        Prefs.d.set(Int(sizeSlider.doubleValue.rounded()), forKey: "huaziSize")
        sizeValue.stringValue = "\(Int(sizeSlider.doubleValue.rounded()))"
        updatePreview()
        onLiveChange?()
    }

    @objc private func autoCollapseChanged() {
        Prefs.d.set(autoCollapseCheck.state == .on, forKey: "autoCollapse")
        onLiveChange?()
    }

    @objc private func quoteStyleChanged() {
        if let id = quoteFontPopup.selectedItem?.representedObject as? String {
            Prefs.d.set(id, forKey: "quoteFamily")
        }
        Prefs.d.set(Int(quoteSizeSlider.doubleValue.rounded()), forKey: "quoteSize")
        quoteSizeValue.stringValue = "\(Int(quoteSizeSlider.doubleValue.rounded()))"
        onLiveChange?()
    }

    @objc private func quoteAutoRefreshChanged() {
        Prefs.d.set(autoRefreshCheck.state == .on, forKey: "quoteAutoRefresh")
        if let minutes = refreshPopup.selectedItem?.representedObject as? Int {
            Prefs.d.set(minutes, forKey: "quoteRefreshMinutes")
        }
        onLiveChange?()
    }

    @objc private func chooseQuoteLogFolder() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.canCreateDirectories = true
        panel.prompt = "选择保存目录"
        if panel.runModal() == .OK, let url = panel.url {
            quoteLogField.stringValue = url.appendingPathComponent("名言记录.jsonl").path
        }
    }

    @objc private func thumbStyleChanged() {
        if let value = focusStylePopup.selectedItem?.representedObject as? String {
            Prefs.d.set(value, forKey: "thumbFocusStyle")
        }
        if let value = restStylePopup.selectedItem?.representedObject as? String {
            Prefs.d.set(value, forKey: "thumbRestStyle")
        }
        onLiveChange?()
    }

    @objc private func thumbnailSecondsChanged() {
        Prefs.d.set(thumbnailSecondsCheck.state == .on, forKey: "thumbnailSeconds")
        onLiveChange?()
    }

    private func updatePreview() {
        preview.attributedStringValue = Huazi.styled("（・_・）今天不想说话", size: CGFloat(Prefs.huaziSize))
    }

    @objc private func save() {
        Prefs.d.set(clamp(Int(focusField.stringValue) ?? 25, 1, 180), forKey: "focusMinutes")
        Prefs.d.set(clamp(Int(shortField.stringValue) ?? 5, 1, 60), forKey: "shortMinutes")
        Prefs.d.set(clamp(Int(longField.stringValue) ?? 15, 1, 120), forKey: "longMinutes")
        Prefs.d.set(windowsField.stringValue, forKey: "restWindows")
        Prefs.d.set(holidaysField.stringValue, forKey: "holidayDates")
        Prefs.d.set(quoteLogField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines), forKey: "quoteLogPath")
        Prefs.d.set(weekendCheck.state == .on, forKey: "restOnWeekends")
        Prefs.d.set(calendarCheck.state == .on, forKey: "calendarSyncEnabled")
        onSave?()
        close()
    }

    @objc private func cancel() {
        close()
    }

    @objc private func requestCalendar() {
        CalendarSync.shared.requestAccess { [weak self] granted in
            self?.calendarStatus.stringValue = granted ? "已授权" : CalendarSync.shared.statusText
        }
    }

    private func clamp(_ value: Int, _ lower: Int, _ upper: Int) -> Int {
        min(upper, max(lower, value))
    }
}
