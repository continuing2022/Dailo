import Foundation

enum DemoData {
    static func now(calendar: Calendar = .current, hour: Int = 14, minute: Int = 20) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 11, day: 13, hour: hour, minute: minute))
            ?? Date(timeIntervalSince1970: 1_794_541_200)
    }

    static func make(calendar: Calendar = .current) -> DailoData {
        let current = now(calendar: calendar)
        let today = DateKey(containing: current, calendar: calendar)
        let createdAt = calendar.date(from: DateComponents(year: 2026, month: 10, day: 1, hour: 12)) ?? current

        let tasks = [
            ReminderTask(title: "吃维生素", iconName: "pill", colorName: .mint, sortIndex: 0, repeat: .daily, slots: [TimeSlot(hour: 7, minute: 30)], createdAt: createdAt),
            ReminderTask(title: "写日报", iconName: "doc.text", colorName: .butter, sortIndex: 1, repeat: .weekdays, slots: [TimeSlot(hour: 9, minute: 0)], createdAt: createdAt),
            ReminderTask(title: "午后散步", iconName: "figure.walk", colorName: .peach, sortIndex: 2, repeat: .daily, slots: [TimeSlot(hour: 12, minute: 30)], createdAt: createdAt),
            ReminderTask(
                title: "喝水",
                iconName: "drop",
                colorName: .sky,
                sortIndex: 3,
                repeat: .daily,
                slots: [
                    TimeSlot(hour: 9, minute: 0),
                    TimeSlot(hour: 15, minute: 30),
                    TimeSlot(hour: 21, minute: 0)
                ],
                createdAt: createdAt
            ),
            ReminderTask(title: "健身", iconName: "dumbbell", colorName: .lilac, sortIndex: 4, repeat: .custom([.monday, .wednesday, .friday]), slots: [TimeSlot(hour: 20, minute: 0)], createdAt: createdAt),
            ReminderTask(title: "拉伸", iconName: "figure.flexibility", colorName: .rose, sortIndex: 5, repeat: .daily, slots: [TimeSlot(hour: 22, minute: 30)], createdAt: createdAt)
        ]

        var checkIns: [CheckIn] = []
        for task in tasks.prefix(2) {
            for slot in task.occurringSlots(on: today, calendar: calendar) {
                checkIns.append(checkIn(task: task, slot: slot, date: today, calendar: calendar))
            }
        }
        for offset in 1...55 {
            let date = today.advanced(by: -offset, calendar: calendar)
            let scheduled = tasks.filter { !$0.occurringSlots(on: date, calendar: calendar).isEmpty }
            let completedCount = historicalCompletedCount(offset: offset, total: scheduled.count)
            for task in scheduled.prefix(completedCount) {
                for slot in task.occurringSlots(on: date, calendar: calendar) {
                    checkIns.append(checkIn(task: task, slot: slot, date: date, calendar: calendar))
                }
            }
        }
        return DailoData(
            tasks: tasks,
            checkIns: checkIns,
            stats: DailoStats(
                bestStreak: 21,
                bestStreakDate: DateKey(year: 2026, month: 10, day: 28)
            )
        )
    }

    private static func historicalCompletedCount(offset: Int, total: Int) -> Int {
        guard offset > 12 else { return total }
        switch offset % 8 {
        case 0:
            return total
        case 1, 2, 7:
            return Int((Double(total) * 0.7).rounded(.up))
        case 3, 4:
            return Int((Double(total) * 0.4).rounded(.up))
        case 5:
            return min((offset / 8).isMultiple(of: 2) ? 1 : 2, total)
        default:
            return 0
        }
    }

    static func makeStress(calendar: Calendar = .current) -> DailoData {
        let current = now(calendar: calendar)
        let firstDate = DateKey(containing: current, calendar: calendar)
        let createdAt = calendar.date(byAdding: .day, value: -1, to: current) ?? current
        let slots = [
            TimeSlot(hour: 8, minute: 0, label: "早晨"),
            TimeSlot(hour: 11, minute: 0, label: "上午"),
            TimeSlot(hour: 14, minute: 30, label: "午后"),
            TimeSlot(hour: 17, minute: 30, label: "傍晚"),
            TimeSlot(hour: 20, minute: 30, label: "晚上")
        ]
        let tasks = (1...20).map { index in
            ReminderTask(
                title: "压力事项 \(index)",
                iconName: "bell",
                colorName: DailoTaskColor.allCases[(index - 1) % DailoTaskColor.allCases.count],
                sortIndex: index - 1,
                repeat: .once(firstDate.advanced(by: (index - 1) % NotificationBudget.rollingWindowDays, calendar: calendar)),
                slots: slots,
                createdAt: createdAt
            )
        }
        return DailoData(tasks: tasks)
    }

    private static func checkIn(
        task: ReminderTask,
        slot: TimeSlot,
        date: DateKey,
        calendar: Calendar
    ) -> CheckIn {
        let completedAt = date.date(atHour: slot.hour, minute: slot.minute + 1, calendar: calendar)
            ?? now(calendar: calendar)
        return CheckIn(taskID: task.id, slotID: slot.id, dateKey: date, completedAt: completedAt, source: .app)
    }
}
