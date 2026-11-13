import XCTest
@testable import Dailo

enum TestFixtures {
    static var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .current
        return calendar
    }

    static func date(
        _ year: Int,
        _ month: Int,
        _ day: Int,
        _ hour: Int = 12,
        _ minute: Int = 0
    ) throws -> Date {
        let value = calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute))
        return try XCTUnwrap(value)
    }

    static func task(
        title: String = "测试",
        rule: RepeatRule = .daily,
        slots: [TimeSlot] = [TimeSlot(hour: 9, minute: 0)],
        skips: Set<DateKey> = []
    ) throws -> ReminderTask {
        ReminderTask(
            title: title,
            iconName: "checkmark",
            colorName: .mint,
            sortIndex: 0,
            repeat: rule,
            slots: slots,
            createdAt: try date(2026, 1, 1),
            skips: skips
        )
    }

    static func checkIn(task: ReminderTask, slot: TimeSlot, date: DateKey) throws -> CheckIn {
        CheckIn(
            taskID: task.id,
            slotID: slot.id,
            dateKey: date,
            completedAt: try self.date(date.year, date.month, date.day, slot.hour, slot.minute),
            source: .app
        )
    }
}
