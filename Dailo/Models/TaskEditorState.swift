import Foundation

enum TaskRepeatKind: String, CaseIterable, Sendable, Equatable {
    case daily
    case weekdays
    case custom
    case once

    var title: String {
        switch self {
        case .daily: "每天"
        case .weekdays: "工作日"
        case .custom: "自定义"
        case .once: "仅一次"
        }
    }
}

struct TaskEditorState: Sendable, Equatable {
    var title: String
    var iconName: String
    var color: DailoTaskColor
    var repeatKind: TaskRepeatKind
    var customDays: Set<Weekday>
    var onceDate: DateKey
    var slots: [TimeSlot]

    init(task: ReminderTask? = nil, now: Date, calendar: Calendar = .current) {
        title = task?.title ?? ""
        iconName = DailoTaskCatalog.validIconName(task?.iconName ?? DailoTaskCatalog.defaultIconName)
        color = task?.colorName ?? DailoTaskCatalog.defaultColor
        onceDate = DateKey(containing: now, calendar: calendar)
        slots = task?.slots ?? [TimeSlot(hour: 9, minute: 0)]
        customDays = [.monday, .wednesday, .friday]
        repeatKind = .daily

        guard let rule = task?.repeat else { return }
        switch rule {
        case .daily:
            repeatKind = .daily
        case .weekdays:
            repeatKind = .weekdays
        case let .custom(days):
            repeatKind = .custom
            customDays = days
        case let .once(date):
            repeatKind = .once
            onceDate = date
        }
    }

    var trimmedTitle: String {
        title.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var normalizedSlots: [TimeSlot] {
        var seen: Set<Int> = []
        return slots
            .filter { (0...23).contains($0.hour) && (0...59).contains($0.minute) }
            .sorted()
            .filter { seen.insert($0.hour * 60 + $0.minute).inserted }
    }

    var isValid: Bool {
        !trimmedTitle.isEmpty
            && !normalizedSlots.isEmpty
            && (repeatKind != .custom || !customDays.isEmpty)
    }

    mutating func setRepeatKind(_ kind: TaskRepeatKind) {
        repeatKind = kind
    }

    mutating func setTime(slotID: UUID?, hour: Int, minute: Int) {
        if let slotID, let index = slots.firstIndex(where: { $0.id == slotID }) {
            slots[index].hour = hour
            slots[index].minute = minute
        } else {
            slots.append(TimeSlot(hour: hour, minute: minute))
        }
        slots = normalizedSlots
    }

    mutating func removeTime(slotID: UUID) {
        guard slots.count > 1 else { return }
        slots.removeAll { $0.id == slotID }
    }

    func makeTask(existing: ReminderTask?, sortIndex: Int, now: Date) -> ReminderTask? {
        guard isValid else { return nil }
        return ReminderTask(
            id: existing?.id ?? UUID(),
            title: trimmedTitle,
            iconName: DailoTaskCatalog.validIconName(iconName),
            colorName: color,
            sortIndex: existing?.sortIndex ?? sortIndex,
            repeat: repeatRule,
            slots: normalizedSlots,
            createdAt: existing?.createdAt ?? now,
            isArchived: existing?.isArchived ?? false,
            archivedOn: existing?.archivedOn,
            skips: existing?.skips ?? []
        )
    }

    private var repeatRule: RepeatRule {
        switch repeatKind {
        case .daily: .daily
        case .weekdays: .weekdays
        case .custom: .custom(customDays)
        case .once: .once(onceDate)
        }
    }
}
