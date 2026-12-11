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
    private let weightPopup = NSPopUpButton(frame: .zero, pullsDown: false)
    private let fillWell = NSColorWell()
    private let strokeWell = NSColorWell()
    private let strokeSlider = NSSlider()
    private let strokeValue = NSTextField(labelWithString: "")
    private let preview = NSTextField(labelWithString: "")

    var onLiveChange: (() -> Void)?

    private static let size = NSSize(width: 520, height: 640)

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

        let huaziTitle = sectionLabel("花字")
        huaziTitle.frame = NSRect(x: 24, y: height - 166, width: 200, height: 16)

        let fontLabel = rowLabel("字体")
        fontLabel.frame = NSRect(x: 24, y: height - 196, width: 30, height: 18)
        fontPopup.frame = NSRect(x: 58, y: height - 200, width: 170, height: 24)
        fontPopup.target = self
        fontPopup.action = #selector(huaziChanged)

        let weightLabel = rowLabel("粗细")
        weightLabel.frame = NSRect(x: 244, y: height - 196, width: 30, height: 18)
        weightPopup.frame = NSRect(x: 278, y: height - 200, width: 80, height: 24)
        weightPopup.target = self
        weightPopup.action = #selector(huaziChanged)

        let fillLabel = rowLabel("颜色")
        fillLabel.frame = NSRect(x: 380, y: height - 196, width: 30, height: 18)
        fillWell.frame = NSRect(x: 414, y: height - 200, width: 44, height: 24)
        fillWell.target = self
        fillWell.action = #selector(huaziChanged)

        let strokeLabel = rowLabel("描边")
        strokeLabel.frame = NSRect(x: 24, y: height - 230, width: 30, height: 18)
        strokeWell.frame = NSRect(x: 58, y: height - 234, width: 44, height: 24)
        strokeWell.target = self
        strokeWell.action = #selector(huaziChanged)

        let strokeWidthLabel = rowLabel("宽度")
        strokeWidthLabel.frame = NSRect(x: 116, y: height - 230, width: 30, height: 18)
        strokeSlider.frame = NSRect(x: 150, y: height - 232, width: 150, height: 20)
        strokeSlider.target = self
        strokeSlider.action = #selector(huaziChanged)
        strokeSlider.minValue = 0
        strokeSlider.maxValue = 8
        strokeSlider.numberOfTickMarks = 9
        strokeSlider.allowsTickMarkValuesOnly = true

        strokeValue.font = .monospacedDigitSystemFont(ofSize: 11, weight: .regular)
        strokeValue.textColor = .secondaryLabelColor
        strokeValue.frame = NSRect(x: 308, y: height - 228, width: 40, height: 16)

        preview.font = .systemFont(ofSize: 12)
        preview.alignment = .center
        preview.frame = NSRect(x: 24, y: height - 276, width: 472, height: 38)

        let restTitle = sectionLabel("硬性休息")
        restTitle.frame = NSRect(x: 24, y: height - 326, width: 200, height: 16)

        let windowsLabel = rowLabel("休息时段")
        windowsLabel.frame = NSRect(x: 24, y: height - 354, width: 70, height: 18)
        windowsField.frame = NSRect(x: 100, y: height - 357, width: 396, height: 22)
        windowsField.placeholderString = "12:00-13:30, 22:30-07:00"

        weekendCheck.frame = NSRect(x: 24, y: height - 384, width: 180, height: 20)

        let holidaysLabel = rowLabel("节假日")
        holidaysLabel.frame = NSRect(x: 24, y: height - 416, width: 70, height: 18)
        holidaysField.frame = NSRect(x: 100, y: height - 419, width: 396, height: 22)
        holidaysField.placeholderString = "2026-01-01, 2026-02-17"

        let hint = NSTextField(labelWithString: "时段格式 HH:mm-HH:mm；节假日格式 yyyy-MM-dd，多项用逗号分隔")
        hint.font = .systemFont(ofSize: 10.5)
        hint.textColor = .tertiaryLabelColor
        hint.frame = NSRect(x: 100, y: height - 440, width: 396, height: 14)

        let calendarTitle = sectionLabel("日历")
        calendarTitle.frame = NSRect(x: 24, y: height - 476, width: 200, height: 16)

        calendarCheck.frame = NSRect(x: 24, y: height - 504, width: 260, height: 20)

        let authButton = makeGlassButton(title: "请求权限", target: self, action: #selector(requestCalendar))
        authButton.controlSize = .regular
        authButton.frame = NSRect(x: 24, y: height - 536, width: 92, height: 24)

        calendarStatus.font = .systemFont(ofSize: 11)
        calendarStatus.textColor = .secondaryLabelColor
        calendarStatus.frame = NSRect(x: 128, y: height - 532, width: 360, height: 16)

        let cancel = makeGlassButton(title: "取消", target: self, action: #selector(cancel))
        cancel.controlSize = .regular
        cancel.frame = NSRect(x: width - 172, y: 20, width: 62, height: 26)

        let save = makeGlassButton(title: "保存", target: self, action: #selector(save))
        save.controlSize = .regular
        save.bezelColor = Phase.focus.accent
        save.frame = NSRect(x: width - 100, y: 20, width: 76, height: 26)

        let views: [NSView] = [heading, durationTitle, focusLabel, focusField, focusUnit,
                               shortLabel, shortField, shortUnit, longLabel, longField, longUnit,
                               huaziTitle, fontLabel, fontPopup, weightLabel, weightPopup, fillLabel, fillWell,
                               strokeLabel, strokeWell, strokeWidthLabel, strokeSlider, strokeValue, preview,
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

        weightPopup.removeAllItems()
        for title in ["常规", "粗", "特粗"] {
            weightPopup.addItem(withTitle: title)
        }
        weightPopup.selectItem(at: min(max(0, Prefs.huaziWeight), 2))

        fillWell.color = Prefs.color(from: Prefs.huaziFill)
        strokeWell.color = Prefs.color(from: Prefs.huaziStroke)
        strokeSlider.doubleValue = Prefs.huaziStrokeWidth
        strokeValue.stringValue = String(format: "%.1f", Prefs.huaziStrokeWidth)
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
        Prefs.d.set(weightPopup.indexOfSelectedItem, forKey: "huaziWeight")
        Prefs.d.set(Prefs.string(from: fillWell.color), forKey: "huaziFill")
        Prefs.d.set(Prefs.string(from: strokeWell.color), forKey: "huaziStroke")
        Prefs.d.set(strokeSlider.doubleValue, forKey: "huaziStrokeWidth")
        strokeValue.stringValue = String(format: "%.1f", strokeSlider.doubleValue)
        updatePreview()
        onLiveChange?()
    }

    private func updatePreview() {
        preview.attributedStringValue = Huazi.styled("（・_・）今天不想说话", size: 15)
    }

    @objc private func save() {
        Prefs.d.set(clamp(Int(focusField.stringValue) ?? 25, 1, 180), forKey: "focusMinutes")
        Prefs.d.set(clamp(Int(shortField.stringValue) ?? 5, 1, 60), forKey: "shortMinutes")
        Prefs.d.set(clamp(Int(longField.stringValue) ?? 15, 1, 120), forKey: "longMinutes")
        Prefs.d.set(windowsField.stringValue, forKey: "restWindows")
        Prefs.d.set(holidaysField.stringValue, forKey: "holidayDates")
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
