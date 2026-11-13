import Foundation

enum TaskDayStatus: Sendable, Equatable {
    case done
    case partial(done: Int, total: Int)
    case missed
    case pending
}

struct DayCounts: Sendable, Equatable {
    let completed: Int
    let pending: Int
    let total: Int
}

extension ReminderTask {
    func status(
        on dateKey: DateKey,
        checkIns: [CheckIn],
        now: Date,
        calendar: Calendar = .current
    ) -> TaskDayStatus {
        let dueSlots = occurringSlots(on: dateKey, calendar: calendar)
        guard !dueSlots.isEmpty else { return .pending }
        let completed = dueSlots.filter { slot in
            checkIns.contains { $0.matches(taskID: id, slotID: slot.id, dateKey: dateKey) }
        }.count

        if completed == dueSlots.count { return .done }
        if completed > 0 { return .partial(done: completed, total: dueSlots.count) }
        let hasMissed = dueSlots.contains { slot in
            dateKey.date(atHour: slot.hour, minute: slot.minute, calendar: calendar).map { $0 < now } ?? false
        }
        return hasMissed ? .missed : .pending
    }
}

enum DaySummary {
    static func counts(
        tasks: [ReminderTask],
        checkIns: [CheckIn],
        on dateKey: DateKey,
        calendar: Calendar = .current
    ) -> DayCounts {
        let due = tasks.flatMap { task in task.occurringSlots(on: dateKey, calendar: calendar).map { (task.id, $0.id) } }
        let dayRecords = checkIns.filter { $0.dateKey == dateKey }
        let completed = due.filter { taskID, slotID in
            dayRecords.contains { $0.matches(taskID: taskID, slotID: slotID, dateKey: dateKey) }
        }.count
        return DayCounts(completed: completed, pending: due.count - completed, total: due.count)
    }
}
