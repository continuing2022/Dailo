import Foundation

struct CheckIn: Identifiable, Codable, Sendable, Equatable {
    enum Source: String, Codable, Sendable, Equatable {
        case app
        case notification
        case widget
    }

    let id: UUID
    var taskID: UUID
    // nil means a whole-day check-in from a widget or future whole-card action. It covers every
    // time slot belonging to this task on dateKey; slot-specific interactions always write an ID.
    var slotID: UUID?
    var dateKey: DateKey
    var completedAt: Date
    var source: Source

    init(
        id: UUID = UUID(),
        taskID: UUID,
        slotID: UUID? = nil,
        dateKey: DateKey,
        completedAt: Date,
        source: Source
    ) {
        self.id = id
        self.taskID = taskID
        self.slotID = slotID
        self.dateKey = dateKey
        self.completedAt = completedAt
        self.source = source
    }

    func matches(taskID: UUID, slotID: UUID, dateKey: DateKey) -> Bool {
        self.taskID == taskID
            && self.dateKey == dateKey
            && (self.slotID == nil || self.slotID == slotID)
    }
}
