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
            ReminderTask(title: "吃维生素", iconName: "pill", color: .mint, sortIndex: 0, repeat: .daily, slots: [TimeSlot(hour: 7, minute: 30)], createdAt: createdAt),
            ReminderTask(title: "写日报", iconName: "doc.text", color: .butter, sortIndex: 1, repeat: .weekdays, slots: [TimeSlot(hour: 9, minute: 0)], createdAt: createdAt),
            ReminderTask(title: "午后散步", iconName: "figure.walk", color: .peach, sortIndex: 2, repeat: .daily, slots: [TimeSlot(hour: 12, minute: 30)], createdAt: createdAt),
            ReminderTask(title: "喝水", iconName: "drop", color: .sky, sortIndex: 3, repeat: .daily, slots: [TimeSlot(hour: 15, minute: 30)], createdAt: createdAt),
            ReminderTask(title: "健身", iconName: "dumbbell", color: .lilac, sortIndex: 4, repeat: .custom([.monday, .wednesday, .friday]), slots: [TimeSlot(hour: 20, minute: 0)], createdAt: createdAt)
        ]

        var checkIns: [CheckIn] = []
        for task in tasks.prefix(2) {
            for slot in task.occurringSlots(on: today, calendar: calendar) {
                checkIns.append(checkIn(task: task, slot: slot, date: today, calendar: calendar))
            }
        }
        for offset in 1...12 {
            let date = today.advanced(by: -offset, calendar: calendar)
            for task in tasks {
                for slot in task.occurringSlots(on: date, calendar: calendar) {
                    checkIns.append(checkIn(task: task, slot: slot, date: date, calendar: calendar))
                }
            }
        }
        return DailoData(tasks: tasks, checkIns: checkIns)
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
