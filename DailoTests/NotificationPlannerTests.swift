import XCTest
@testable import Dailo

final class NotificationPlannerTests: XCTestCase {
    func testSevenDayWindowIncludesFinalMinuteAndExcludesNextDay() throws {
        let now = try TestFixtures.date(2026, 1, 1, 4)
        let firstDate = DateKey(containing: now, calendar: TestFixtures.calendar)
        let includedDate = firstDate.advanced(by: NotificationBudget.rollingWindowDays - 1, calendar: TestFixtures.calendar)
        let excludedDate = includedDate.advanced(by: 1, calendar: TestFixtures.calendar)
        let included = try TestFixtures.task(
            title: "第七天",
            rule: .once(includedDate),
            slots: [TimeSlot(hour: 23, minute: 59)]
        )
        let excluded = try TestFixtures.task(
            title: "第八天",
            rule: .once(excludedDate),
            slots: [TimeSlot(hour: 0, minute: 1)]
        )

        let plans = NotificationPlanner.plan(
            tasks: [included, excluded],
            checkIns: [],
            now: now,
            calendar: TestFixtures.calendar
        )

        XCTAssertEqual(plans.map(\.taskID), [included.id])
    }

    func testCheckedInSlotIsNotScheduled() throws {
        let now = try TestFixtures.date(2026, 1, 2, 8)
        let slot = TimeSlot(hour: 9, minute: 0)
        let task = try TestFixtures.task(slots: [slot])
        let dateKey = DateKey(containing: now, calendar: TestFixtures.calendar)
        let checkIn = try TestFixtures.checkIn(task: task, slot: slot, date: dateKey)

        let plans = NotificationPlanner.plan(
            tasks: [task],
            checkIns: [checkIn],
            now: now,
            calendar: TestFixtures.calendar
        )

        XCTAssertFalse(plans.contains { $0.dateKey == dateKey && $0.slotID == slot.id })
    }

    func testExpiredAndFiveSecondSlotsAreNotScheduled() throws {
        let now = try TestFixtures.date(2026, 1, 2, 8, 59).addingTimeInterval(55)
        let expired = TimeSlot(hour: 8, minute: 59)
        let boundary = TimeSlot(hour: 9, minute: 0)
        let future = TimeSlot(hour: 9, minute: 1)
        let task = try TestFixtures.task(slots: [expired, boundary, future])

        let plans = NotificationPlanner.plan(
            tasks: [task],
            checkIns: [],
            now: now,
            calendar: TestFixtures.calendar
        )

        let dateKey = DateKey(containing: now, calendar: TestFixtures.calendar)
        let todaySlots = plans.filter { $0.dateKey == dateKey }.map(\.slotID)
        XCTAssertEqual(todaySlots, [future.id])
    }

    func testTwentyByFiveIsLimitedToSixtyAndSorted() throws {
        let now = try TestFixtures.date(2026, 1, 2, 6)
        let slots = (8...12).map { TimeSlot(hour: $0, minute: 0) }
        let tasks = try (0..<20).map { index in
            try TestFixtures.task(title: "事项 \(index)", slots: slots)
        }

        let plans = NotificationPlanner.plan(
            tasks: tasks,
            checkIns: [],
            now: now,
            calendar: TestFixtures.calendar
        )

        XCTAssertEqual(plans.count, NotificationBudget.scheduledLimit)
        XCTAssertEqual(plans.map(\.fireDate), plans.map(\.fireDate).sorted())
    }

    func testSkippedTaskDateSchedulesNoSlots() throws {
        let now = try TestFixtures.date(2026, 1, 2, 6)
        let dateKey = DateKey(containing: now, calendar: TestFixtures.calendar)
        let task = try TestFixtures.task(
            slots: [TimeSlot(hour: 9, minute: 0), TimeSlot(hour: 18, minute: 0)],
            skips: [dateKey]
        )

        let plans = NotificationPlanner.plan(
            tasks: [task],
            checkIns: [],
            now: now,
            calendar: TestFixtures.calendar
        )

        XCTAssertFalse(plans.contains { $0.taskID == task.id && $0.dateKey == dateKey })
    }

    func testCancelSkipRestoresScheduledSlots() throws {
        let now = try TestFixtures.date(2026, 1, 2, 6)
        let dateKey = DateKey(containing: now, calendar: TestFixtures.calendar)
        var task = try TestFixtures.task(
            slots: [TimeSlot(hour: 9, minute: 0)],
            skips: [dateKey]
        )
        task.skips.remove(dateKey)

        let plans = NotificationPlanner.plan(
            tasks: [task],
            checkIns: [],
            now: now,
            calendar: TestFixtures.calendar
        )

        XCTAssertTrue(plans.contains { $0.taskID == task.id && $0.dateKey == dateKey })
    }

    func testNotificationCompletionSuppressesRemainingTaskSlotsForDate() throws {
        let now = try TestFixtures.date(2026, 1, 2, 8)
        let first = TimeSlot(hour: 9, minute: 0)
        let second = TimeSlot(hour: 18, minute: 0)
        let task = try TestFixtures.task(slots: [first, second])
        let dateKey = DateKey(containing: now, calendar: TestFixtures.calendar)
        let checkIn = CheckIn(
            taskID: task.id,
            slotID: first.id,
            dateKey: dateKey,
            completedAt: now,
            source: .notification
        )

        let plans = NotificationPlanner.plan(
            tasks: [task], checkIns: [checkIn], now: now, calendar: TestFixtures.calendar
        )

        XCTAssertFalse(plans.contains { $0.taskID == task.id && $0.dateKey == dateKey })
    }

    func testIdentifiersAreStableForSameInput() throws {
        let now = try TestFixtures.date(2026, 1, 2, 6)
        let task = try TestFixtures.task()
        let first = NotificationPlanner.plan(
            tasks: [task], checkIns: [], now: now, calendar: TestFixtures.calendar
        )
        let second = NotificationPlanner.plan(
            tasks: [task], checkIns: [], now: now, calendar: TestFixtures.calendar
        )

        XCTAssertEqual(first.map(\.id), second.map(\.id))
    }
}
