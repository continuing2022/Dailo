import Foundation

struct HeatmapDay: Identifiable, Sendable, Equatable {
    let dateKey: DateKey
    let completed: Int
    let scheduled: Int
    let isFuture: Bool

    var id: DateKey { dateKey }
    var ratio: Double { scheduled == 0 ? 0 : Double(completed) / Double(scheduled) }
}

struct TaskCompletionRate: Identifiable, Sendable, Equatable {
    let task: ReminderTask
    let completedDays: Int
    let scheduledDays: Int
    let streak: Int

    var id: UUID { task.id }
    var ratio: Double {
        scheduledDays == 0 ? 0 : Double(completedDays) / Double(scheduledDays)
    }
}

enum StatsCalculator {
    static let windowDays = 56

    static func recentDates(
        through today: DateKey,
        calendar: Calendar = .current
    ) -> [DateKey] {
        (0..<windowDays).map { today.advanced(by: $0 - (windowDays - 1), calendar: calendar) }
    }

    static func heatmapDates(
        containing today: DateKey,
        calendar: Calendar = .current
    ) -> [DateKey] {
        let weekdayIndex = Weekday.ordered.firstIndex(of: today.weekday(calendar: calendar) ?? .monday) ?? 0
        let start = today.advanced(by: -weekdayIndex - 7 * 7, calendar: calendar)
        return (0..<windowDays).map { start.advanced(by: $0, calendar: calendar) }
    }

    static func heatmap(
        data: DailoData,
        today: DateKey,
        calendar: Calendar = .current
    ) -> [HeatmapDay] {
        heatmapDates(containing: today, calendar: calendar).map { date in
            let scheduled = data.tasks.filter {
                $0.isActive(on: date) && !$0.skips.contains(date) && $0.isScheduled(on: date, calendar: calendar)
            }
            let completed = scheduled.filter { isComplete($0, on: date, checkIns: data.checkIns) }.count
            return HeatmapDay(
                dateKey: date,
                completed: completed,
                scheduled: scheduled.count,
                isFuture: date > today
            )
        }
    }

    static func taskRates(
        data: DailoData,
        today: DateKey,
        calendar: Calendar = .current
    ) -> [TaskCompletionRate] {
        let dates = recentDates(through: today, calendar: calendar)
        return data.tasks.filter { !$0.isArchived }.map { task in
            let scheduled = dates.filter {
                !task.skips.contains($0) && task.isScheduled(on: $0, calendar: calendar)
            }
            let completed = scheduled.filter { isComplete(task, on: $0, checkIns: data.checkIns) }.count
            let todayIsPending = task.isScheduled(on: today, calendar: calendar)
                && !task.skips.contains(today)
                && !isComplete(task, on: today, checkIns: data.checkIns)
            let streakDate = todayIsPending ? today.advanced(by: -1, calendar: calendar) : today
            return TaskCompletionRate(
                task: task,
                completedDays: completed,
                scheduledDays: scheduled.count,
                streak: StreakCalculator.taskStreak(
                    task: task,
                    checkIns: data.checkIns,
                    asOf: streakDate,
                    calendar: calendar
                )
            )
        }.sorted {
            if $0.ratio != $1.ratio { return $0.ratio > $1.ratio }
            return ($0.task.sortIndex, $0.task.title) < ($1.task.sortIndex, $1.task.title)
        }
    }

    private static func isComplete(
        _ task: ReminderTask,
        on date: DateKey,
        checkIns: [CheckIn]
    ) -> Bool {
        task.slots.allSatisfy { slot in
            checkIns.contains { $0.matches(taskID: task.id, slotID: slot.id, dateKey: date) }
        }
    }
}
