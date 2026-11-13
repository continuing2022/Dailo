import Foundation

struct WidgetTimelineEntryModel: Sendable, Equatable {
    let date: Date
    let snapshot: WidgetSnapshot
}

enum WidgetTimelineBuilder {
    static func build(
        snapshot: WidgetSnapshot,
        now: Date,
        calendar: Calendar = .current
    ) -> [WidgetTimelineEntryModel] {
        let end = now.addingTimeInterval(DailoMetrics.widgetTimelineDuration)
        let refreshDates = snapshot.timelineItems.compactMap { item -> Date? in
            let date = item.scheduledAt.addingTimeInterval(-DailoMetrics.widgetRefreshLead)
            return date > now && date <= end ? date : nil
        }
        let dates = Array(Set([now] + refreshDates)).sorted()
        return dates.prefix(DailoMetrics.widgetTimelineMaximumEntries).map {
            WidgetTimelineEntryModel(
                date: $0,
                snapshot: project(snapshot: snapshot, at: $0, calendar: calendar)
            )
        }
    }

    static func project(
        snapshot: WidgetSnapshot,
        at date: Date,
        calendar: Calendar = .current
    ) -> WidgetSnapshot {
        let dateKey = DateKey(containing: date, calendar: calendar)
        let candidates = snapshot.timelineItems.filter {
            DateKey(containing: $0.scheduledAt, calendar: calendar) == dateKey
        }
        var representatives = representatives(from: candidates, at: date)
        let nextID = representatives.first {
            !$0.isDone && $0.scheduledAt >= date
        }?.slotID
        representatives = representatives.map { item in
            var projected = item
            projected.isMissed = !item.isDone && item.scheduledAt < date
            projected.isNext = item.slotID == nextID
            return projected
        }
        let visible = visibleItems(from: representatives)
        let completed = visible.filter(\.isDone).count
        let next = visible.first(where: \.isNext).map {
            WidgetNextItem(time: $0.time, title: $0.title)
        }
        return WidgetSnapshot(
            generatedAt: date,
            dateKey: dateKey,
            todayTotal: visible.count,
            todayCompleted: completed,
            remaining: visible.count - completed,
            streak: snapshot.streak,
            nextItem: next,
            items: visible,
            timelineItems: snapshot.timelineItems
        )
    }

    private static func representatives(from items: [WidgetItem], at date: Date) -> [WidgetItem] {
        Dictionary(grouping: items, by: \.taskID).values.compactMap { slots in
            let sorted = slots.sorted { $0.scheduledAt < $1.scheduledAt }
            if sorted.allSatisfy(\.isDone) { return sorted.first }
            return sorted.first { !$0.isDone && $0.scheduledAt >= date }
                ?? sorted.last { !$0.isDone }
        }.sorted { $0.scheduledAt < $1.scheduledAt }
    }

    private static func visibleItems(from items: [WidgetItem]) -> [WidgetItem] {
        let useful = items.filter { $0.isDone || !$0.isMissed }
        let missed = items.filter { !$0.isDone && $0.isMissed }
        return Array((useful + missed).prefix(WidgetSnapshot.maximumVisibleItems))
            .sorted { $0.scheduledAt < $1.scheduledAt }
    }
}
