import Foundation

struct ReminderNotificationInfo: Sendable, Equatable {
    let taskID: UUID
    let slotID: UUID
    let dateKey: DateKey

    init?(userInfo: [String: String]) {
        guard userInfo["kind"] == NotificationBudget.reminderKind,
              let taskValue = userInfo["taskID"],
              let slotValue = userInfo["slotID"],
              let dateValue = userInfo["dateKey"],
              let taskID = UUID(uuidString: taskValue),
              let slotID = UUID(uuidString: slotValue),
              let dateKey = DateKey(stringValue: dateValue) else { return nil }
        self.taskID = taskID
        self.slotID = slotID
        self.dateKey = dateKey
    }

    func makeCheckIn(completedAt: Date) -> CheckIn {
        CheckIn(
            taskID: taskID,
            slotID: slotID,
            dateKey: dateKey,
            completedAt: completedAt,
            source: .notification
        )
    }
}

struct SnoozePlan: Sendable, Equatable {
    let info: ReminderNotificationInfo
    let title: String
    let subtitle: String
    let fireDate: Date

    static func make(
        info: ReminderNotificationInfo,
        title: String,
        subtitle: String,
        now: Date,
        minutes: Int = AppSettings().snoozeMinutes
    ) -> SnoozePlan {
        SnoozePlan(
            info: info,
            title: title,
            subtitle: subtitle,
            fireDate: now.addingTimeInterval(NotificationBudget.snoozeInterval(minutes: minutes))
        )
    }

    var id: String {
        NotificationBudget.snoozeIdentifier(
            taskID: info.taskID,
            slotID: info.slotID,
            dateKey: info.dateKey,
            fireDate: fireDate
        )
    }

    var userInfo: [String: String] {
        [
            "taskID": info.taskID.uuidString,
            "slotID": info.slotID.uuidString,
            "dateKey": info.dateKey.stringValue,
            "kind": NotificationBudget.reminderKind
        ]
    }
}
