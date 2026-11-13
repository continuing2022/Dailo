import Foundation

struct StreakSummary: Sendable, Equatable {
    let current: Int
    let best: Int
    let bestDate: DateKey?

    init(current: Int, best: Int, bestDate: DateKey? = nil) {
        self.current = current
        self.best = best
        self.bestDate = bestDate
    }
}

enum StreakCalculator {
    private enum DayResult {
        case complete
        case incomplete
        case neutral
    }

    static func taskStreak(
        task: ReminderTask,
        checkIns: [CheckIn],
        asOf endDate: DateKey,
        calendar: Calendar = .current
    ) -> Int {
        let taskCheckIns = checkIns.filter { $0.taskID == task.id }
        return summarize(
            dates: dates(tasks: [task], checkIns: taskCheckIns, through: endDate, calendar: calendar),
            result: { taskResult(task: task, checkIns: taskCheckIns, date: $0, calendar: calendar) }
        ).current
    }

    static func globalStreak(
        tasks: [ReminderTask],
        checkIns: [CheckIn],
        asOf endDate: DateKey,
        calendar: Calendar = .current
    ) -> Int {
        globalSummary(tasks: tasks, checkIns: checkIns, through: endDate, calendar: calendar).current
    }

    static func globalSummary(
        tasks: [ReminderTask],
        checkIns: [CheckIn],
        through endDate: DateKey,
        calendar: Calendar = .current
    ) -> StreakSummary {
        summarize(
            dates: dates(tasks: tasks, checkIns: checkIns, through: endDate, calendar: calendar),
            result: { globalResult(tasks: tasks, checkIns: checkIns, date: $0, calendar: calendar) }
        )
    }

    private static func summarize(
        dates: [DateKey],
        result: (DateKey) -> DayResult
    ) -> StreakSummary {
        var running = 0
        var best = 0
        var bestDate: DateKey?
        for date in dates {
            switch result(date) {
            case .complete:
                running += 1
                if running > best {
                    best = running
                    bestDate = date
                }
            case .incomplete:
                running = 0
            case .neutral:
                break
            }
        }
        return StreakSummary(current: running, best: best, bestDate: bestDate)
    }

    private static func dates(
        tasks: [ReminderTask],
        checkIns: [CheckIn],
        through endDate: DateKey,
        calendar: Calendar
    ) -> [DateKey] {
        let firstTask = tasks.map { DateKey(containing: $0.createdAt, calendar: calendar) }.min()
        let firstCheckIn = checkIns.map(\.dateKey).min()
        let start = [firstTask, firstCheckIn].compactMap { $0 }.max()
        guard let start, start <= endDate else { return [] }
        var result: [DateKey] = []
        var cursor = start
        while cursor <= endDate {
            result.append(cursor)
            cursor = cursor.advanced(by: 1, calendar: calendar)
        }
        return result
    }

    private static func taskResult(
        task: ReminderTask,
        checkIns: [CheckIn],
        date: DateKey,
        calendar: Calendar
    ) -> DayResult {
        guard task.isActive(on: date), task.isScheduled(on: date, calendar: calendar) else { return .neutral }
        guard !task.skips.contains(date) else { return .neutral }
        let complete = task.slots.allSatisfy { slot in
            checkIns.contains { $0.matches(taskID: task.id, slotID: slot.id, dateKey: date) }
        }
        return complete ? .complete : .incomplete
    }

    private static func globalResult(
        tasks: [ReminderTask],
        checkIns: [CheckIn],
        date: DateKey,
        calendar: Calendar
    ) -> DayResult {
        let scheduled = tasks.filter { $0.isActive(on: date) && $0.isScheduled(on: date, calendar: calendar) }
        guard !scheduled.isEmpty else { return .neutral }
        let active = scheduled.filter { !$0.skips.contains(date) }
        guard !active.isEmpty else { return .neutral }
        let complete = active.allSatisfy { task in
            task.slots.allSatisfy { slot in
                checkIns.contains { $0.matches(taskID: task.id, slotID: slot.id, dateKey: date) }
            }
        }
        return complete ? .complete : .incomplete
    }
}
