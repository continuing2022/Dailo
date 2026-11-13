import Foundation

enum WidgetSnapshotBuilder {
    static func build(
        data: DailoData,
        now: Date,
        calendar: Calendar = .current
    ) -> WidgetSnapshot {
        let today = DateKey(containing: now, calendar: calendar)
        let end = now.addingTimeInterval(DailoMetrics.widgetTimelineDuration)
        var timelineItems: [WidgetItem] = []
        for offset in 0...2 {
            let date = today.advanced(by: offset, calendar: calendar)
            timelineItems.append(contentsOf: rawItems(data: data, date: date, calendar: calendar))
        }
        timelineItems = timelineItems.filter {
            DateKey(containing: $0.scheduledAt, calendar: calendar) == today || $0.scheduledAt <= end
        }
        let base = WidgetSnapshot(
            generatedAt: now,
            dateKey: today,
            todayTotal: 0,
            todayCompleted: 0,
            remaining: 0,
            streak: streak(data: data, today: today, calendar: calendar),
            nextItem: nil,
            items: [],
            timelineItems: timelineItems
        )
        return WidgetTimelineBuilder.project(snapshot: base, at: now, calendar: calendar)
    }

    private static func rawItems(
        data: DailoData,
        date: DateKey,
        calendar: Calendar
    ) -> [WidgetItem] {
        data.tasks.sorted { ($0.sortIndex, $0.title) < ($1.sortIndex, $1.title) }
            .flatMap { task in
                task.occurringSlots(on: date, calendar: calendar).compactMap { slot in
                    guard let scheduledAt = date.date(
                        atHour: slot.hour,
                        minute: slot.minute,
                        calendar: calendar
                    ) else { return nil }
                    let isDone = data.checkIns.contains {
                        $0.matches(taskID: task.id, slotID: slot.id, dateKey: date)
                    }
                    return WidgetItem(
                        slotID: slot.id,
                        taskID: task.id,
                        time: slot.formattedTime,
                        title: task.title,
                        iconName: task.iconName,
                        colorName: task.colorName.rawValue,
                        scheduledAt: scheduledAt,
                        isDone: isDone,
                        isNext: false,
                        isMissed: false
                    )
                }
            }
    }

    private static func streak(
        data: DailoData,
        today: DateKey,
        calendar: Calendar
    ) -> Int {
        let todayTasks = data.tasks.filter {
            !$0.occurringSlots(on: today, calendar: calendar).isEmpty
        }
        let todayComplete = !todayTasks.isEmpty && todayTasks.allSatisfy { task in
            task.occurringSlots(on: today, calendar: calendar).allSatisfy { slot in
                data.checkIns.contains {
                    $0.matches(taskID: task.id, slotID: slot.id, dateKey: today)
                }
            }
        }
        let through = todayComplete ? today : today.advanced(by: -1, calendar: calendar)
        return StreakCalculator.globalStreak(
            tasks: data.tasks,
            checkIns: data.checkIns,
            asOf: through,
            calendar: calendar
        )
    }
}
