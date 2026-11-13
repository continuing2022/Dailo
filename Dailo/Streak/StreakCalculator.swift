import Foundation

struct StreakSummary: Sendable, Equatable {
    let current: Int
    let best: Int
}

enum StreakCalculator {
    private enum DayResult {
        case complete
        case incomplete
        case neutral
    }

    static func global(
        tasks: [ReminderTask],
        checkIns: [CheckIn],
        through endDate: DateKey,
        calendar: Calendar = .current
    ) -> StreakSummary {
        guard let earliest = tasks.map({ DateKey(containing: $0.createdAt, calendar: calendar) }).min(), earliest <= endDate else {
            return StreakSummary(current: 0, best: 0)
        }

        var dates: [DateKey] = []
        var cursor = earliest
        while cursor <= endDate {
            dates.append(cursor)
            cursor = cursor.advanced(by: 1, calendar: calendar)
        }

        var running = 0
        var best = 0
        for date in dates {
            switch result(tasks: tasks, checkIns: checkIns, date: date, calendar: calendar) {
            case .complete:
                running += 1
                best = max(best, running)
            case .incomplete:
                running = 0
            case .neutral:
                break
            }
        }

        var current = 0
        for date in dates.reversed() {
            switch result(tasks: tasks, checkIns: checkIns, date: date, calendar: calendar) {
            case .complete:
                current += 1
            case .incomplete:
                return StreakSummary(current: current, best: best)
            case .neutral:
                continue
            }
        }
        return StreakSummary(current: current, best: best)
    }

    private static func result(
        tasks: [ReminderTask],
        checkIns: [CheckIn],
        date: DateKey,
        calendar: Calendar
    ) -> DayResult {
        let due = tasks.flatMap { task in task.occurringSlots(on: date, calendar: calendar).map { (task.id, $0.id) } }
        guard !due.isEmpty else { return .neutral }
        let dayRecords = checkIns.filter { $0.dateKey == date }
        let isComplete = due.allSatisfy { taskID, slotID in
            dayRecords.contains { $0.matches(taskID: taskID, slotID: slotID, dateKey: date) }
        }
        return isComplete ? .complete : .incomplete
    }
}
