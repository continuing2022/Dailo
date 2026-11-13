import Foundation

enum NotificationBudget {
    static let scheduledLimit = 60
    static let rollingWindowDays = 7
    static let expirationGraceSeconds: TimeInterval = 5
    static func snoozeInterval(minutes: Int) -> TimeInterval { TimeInterval(minutes * 60) }
    static let summaryIdentifier = "dailo.summary"
    static let summaryHour = 21
    static let debounceInterval: TimeInterval = 0.3
    static let debugDumpDelay: TimeInterval = 5
    static let backgroundRefreshInterval: TimeInterval = 60 * 60
    static let dayBoundaryHour = 4

    static let identifierPrefix = "dailo."
    static let snoozeIdentifierPrefix = "dailo.snooze."
    static let categoryIdentifier = "dailo.reminder"
    static let doneActionIdentifier = "dailo.done"
    static let snoozeActionIdentifier = "dailo.snooze"
    static let reminderKind = "reminder"
    static let backgroundRefreshIdentifier = "com.dailo.app.refresh"

    static func identifier(taskID: UUID, slotID: UUID, dateKey: DateKey) -> String {
        "\(identifierPrefix)\(taskID.uuidString).\(slotID.uuidString).\(dateKey.stringValue)"
    }

    static func snoozeIdentifier(
        taskID: UUID,
        slotID: UUID,
        dateKey: DateKey,
        fireDate: Date
    ) -> String {
        let timestamp = Int(fireDate.timeIntervalSince1970)
        return "\(snoozeIdentifierPrefix)\(taskID.uuidString).\(slotID.uuidString).\(dateKey.stringValue).\(timestamp)"
    }
}
