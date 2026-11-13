import Foundation

enum StreakRecorder {
    static func observe(
        data: inout DailoData,
        today: DateKey,
        calendar: Calendar = .current
    ) {
        let counts = DaySummary.counts(
            tasks: data.tasks,
            checkIns: data.checkIns,
            on: today,
            calendar: calendar
        )
        let through = counts.total > 0 && counts.completed == counts.total
            ? today
            : today.advanced(by: -1, calendar: calendar)
        let summary = StreakCalculator.globalSummary(
            tasks: data.tasks,
            checkIns: data.checkIns,
            through: through,
            calendar: calendar
        )
        guard summary.best > data.stats.bestStreak else { return }
        data.stats.bestStreak = summary.best
        data.stats.bestStreakDate = summary.bestDate
    }
}
