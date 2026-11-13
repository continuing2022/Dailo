import Foundation

struct ReminderTask: Identifiable, Codable, Sendable, Equatable {
    let id: UUID
    var title: String
    var iconName: String
    var colorName: DailoTaskColor
    var sortIndex: Int
    var `repeat`: RepeatRule
    var slots: [TimeSlot]
    var createdAt: Date
    var isArchived: Bool
    var skips: Set<DateKey>

    init(
        id: UUID = UUID(),
        title: String,
        iconName: String,
        colorName: DailoTaskColor,
        sortIndex: Int,
        repeat repeatRule: RepeatRule,
        slots: [TimeSlot],
        createdAt: Date,
        isArchived: Bool = false,
        skips: Set<DateKey> = []
    ) {
        self.id = id
        self.title = title
        self.iconName = iconName
        self.colorName = colorName
        self.sortIndex = sortIndex
        self.repeat = repeatRule
        self.slots = slots.sorted()
        self.createdAt = createdAt
        self.isArchived = isArchived
        self.skips = skips
    }

    func occurringSlots(on dateKey: DateKey, calendar: Calendar = .current) -> [TimeSlot] {
        guard !isArchived,
              !skips.contains(dateKey),
              isScheduled(on: dateKey, calendar: calendar) else {
            return []
        }
        return slots.sorted()
    }

    func isScheduled(on dateKey: DateKey, calendar: Calendar = .current) -> Bool {
        dateKey >= DateKey(containing: createdAt, calendar: calendar)
            && `repeat`.occurs(on: dateKey, calendar: calendar)
    }
}
