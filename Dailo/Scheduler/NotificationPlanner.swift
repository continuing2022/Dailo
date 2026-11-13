import Foundation

struct PlannedReminder: Sendable, Equatable {
    let id: String
    let title: String
    let subtitle: String
    let fireDate: Date
    let taskID: UUID
    let slotID: UUID
    let dateKey: DateKey

    var userInfo: [String: String] {
        [
            "taskID": taskID.uuidString,
            "slotID": slotID.uuidString,
            "dateKey": dateKey.stringValue,
            "kind": NotificationBudget.reminderKind
        ]
    }
}

enum NotificationPlanner {
    static func plan(
        tasks: [ReminderTask],
        checkIns: [CheckIn],
        now: Date,
        calendar: Calendar = .current,
        limit: Int = NotificationBudget.scheduledLimit
    ) -> [PlannedReminder] {
        let firstDate = DateKey(containing: now, calendar: calendar)
        let earliestFireDate = now.addingTimeInterval(NotificationBudget.expirationGraceSeconds)
        var reminders: [PlannedReminder] = []

        for offset in 0..<NotificationBudget.rollingWindowDays {
            let dateKey = firstDate.advanced(by: offset, calendar: calendar)
            for task in tasks {
                guard !task.isArchived else { continue }
                let notificationCompletion = checkIns.contains {
                    $0.taskID == task.id
                        && $0.dateKey == dateKey
                        && $0.source == .notification
                }
                guard !notificationCompletion else { continue }
                for slot in task.occurringSlots(on: dateKey, calendar: calendar) {
                    guard let fireDate = dateKey.date(
                        atHour: slot.hour,
                        minute: slot.minute,
                        calendar: calendar
                    ), fireDate > earliestFireDate else { continue }
                    let isComplete = checkIns.contains {
                        $0.matches(taskID: task.id, slotID: slot.id, dateKey: dateKey)
                    }
                    guard !isComplete else { continue }
                    reminders.append(
                        PlannedReminder(
                            id: NotificationBudget.identifier(
                                taskID: task.id,
                                slotID: slot.id,
                                dateKey: dateKey
                            ),
                            title: task.title,
                            subtitle: slot.label?.nilIfEmpty ?? slot.formattedTime,
                            fireDate: fireDate,
                            taskID: task.id,
                            slotID: slot.id,
                            dateKey: dateKey
                        )
                    )
                }
            }
        }

        return reminders.sorted(by: reminderOrder).prefix(max(0, limit)).map { $0 }
    }

    private static func reminderOrder(_ lhs: PlannedReminder, _ rhs: PlannedReminder) -> Bool {
        if lhs.fireDate != rhs.fireDate { return lhs.fireDate < rhs.fireDate }
        return lhs.id < rhs.id
    }
}

private extension String {
    var nilIfEmpty: String? { isEmpty ? nil : self }
}
