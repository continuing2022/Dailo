import Foundation

enum TodayRowState: Sendable, Equatable {
    case pending
    case next
    case done
    case missed
    case skipped
}

enum DayPeriod: Int, CaseIterable, Sendable {
    case morning
    case afternoon
    case evening

    var title: String {
        switch self {
        case .morning: "上午"
        case .afternoon: "下午"
        case .evening: "晚上"
        }
    }

    init(hour: Int) {
        if hour < 12 { self = .morning }
        else if hour < 18 { self = .afternoon }
        else { self = .evening }
    }
}

struct TodayOccurrence: Identifiable, Sendable, Equatable {
    var id: UUID { slot.id }
    let task: ReminderTask
    let slot: TimeSlot
    let scheduledAt: Date
    var state: TodayRowState
    var period: DayPeriod { DayPeriod(hour: slot.hour) }
}

struct TodaySection: Identifiable, Sendable, Equatable {
    var id: Int { period.rawValue }
    let period: DayPeriod
    let rows: [TodayOccurrence]
    var handledCount: Int { rows.filter { $0.state == .done || $0.state == .missed }.count }
    var countedRows: [TodayOccurrence] { rows.filter { $0.state != .skipped } }
}

struct TodayPresentation: Sendable, Equatable {
    let dateKey: DateKey
    let rows: [TodayOccurrence]
    let sections: [TodaySection]
    let completedCount: Int
    let totalCount: Int
    let next: TodayOccurrence?

    var remainingCount: Int { totalCount - completedCount }
    var progress: Double { totalCount == 0 ? 0 : Double(completedCount) / Double(totalCount) }
    var allSkipped: Bool { !rows.isEmpty && rows.allSatisfy { $0.state == .skipped } }
}

enum TodayPresentationBuilder {
    static func build(
        data: DailoData,
        now: Date,
        calendar: Calendar = .current
    ) -> TodayPresentation {
        let dateKey = DateKey(containing: now, calendar: calendar)
        var rows = data.tasks
            .filter { !$0.isArchived && $0.isScheduled(on: dateKey, calendar: calendar) }
            .sorted { ($0.sortIndex, $0.title) < ($1.sortIndex, $1.title) }
            .flatMap { task in
                task.slots.sorted().compactMap { slot -> TodayOccurrence? in
                    guard let scheduledAt = dateKey.date(atHour: slot.hour, minute: slot.minute, calendar: calendar) else { return nil }
                    let done = data.checkIns.contains {
                        $0.matches(taskID: task.id, slotID: slot.id, dateKey: dateKey)
                    }
                    let state: TodayRowState
                    if task.skips.contains(dateKey) {
                        state = .skipped
                    } else {
                        state = done ? .done : (scheduledAt < now ? .missed : .pending)
                    }
                    return TodayOccurrence(task: task, slot: slot, scheduledAt: scheduledAt, state: state)
                }
            }
            .sorted { lhs, rhs in
                if lhs.scheduledAt == rhs.scheduledAt { return lhs.task.sortIndex < rhs.task.sortIndex }
                return lhs.scheduledAt < rhs.scheduledAt
            }

        let nextIndex = rows.indices.first { rows[$0].state == .pending }
        if let nextIndex { rows[nextIndex].state = .next }
        let sections = DayPeriod.allCases.compactMap { period -> TodaySection? in
            let periodRows = rows.filter { $0.period == period }
            return periodRows.isEmpty ? nil : TodaySection(period: period, rows: periodRows)
        }
        let countedRows = rows.filter { $0.state != .skipped }
        let completed = countedRows.filter { $0.state == .done }.count
        return TodayPresentation(
            dateKey: dateKey,
            rows: rows,
            sections: sections,
            completedCount: completed,
            totalCount: countedRows.count,
            next: rows.first { $0.state == .next }
        )
    }
}
