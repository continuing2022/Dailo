import XCTest
@testable import Dailo

final class TaskStatusTests: XCTestCase {
    private let day = DateKey(year: 2026, month: 11, day: 13)

    func testAllSlotsCompletedIsDone() throws {
        let slots = [TimeSlot(hour: 9, minute: 0), TimeSlot(hour: 15, minute: 0)]
        let task = try TestFixtures.task(slots: slots)
        let checkIns = try slots.map { try TestFixtures.checkIn(task: task, slot: $0, date: day) }
        let status = task.status(
            on: day,
            checkIns: checkIns,
            now: try TestFixtures.date(2026, 11, 13, 16),
            calendar: TestFixtures.calendar
        )
        XCTAssertEqual(status, .done)
    }

    func testSomeSlotsCompletedIsPartial() throws {
        let slots = [TimeSlot(hour: 9, minute: 0), TimeSlot(hour: 15, minute: 0)]
        let task = try TestFixtures.task(slots: slots)
        let first = try TestFixtures.checkIn(task: task, slot: slots[0], date: day)
        let status = task.status(
            on: day,
            checkIns: [first],
            now: try TestFixtures.date(2026, 11, 13, 16),
            calendar: TestFixtures.calendar
        )
        XCTAssertEqual(status, .partial(done: 1, total: 2))
    }

    func testPastUnfinishedSlotIsMissed() throws {
        let task = try TestFixtures.task(slots: [TimeSlot(hour: 9, minute: 0)])
        let status = task.status(
            on: day,
            checkIns: [],
            now: try TestFixtures.date(2026, 11, 13, 10),
            calendar: TestFixtures.calendar
        )
        XCTAssertEqual(status, .missed)
    }

    func testFutureUnfinishedSlotIsPending() throws {
        let task = try TestFixtures.task(slots: [TimeSlot(hour: 15, minute: 0)])
        let status = task.status(
            on: day,
            checkIns: [],
            now: try TestFixtures.date(2026, 11, 13, 10),
            calendar: TestFixtures.calendar
        )
        XCTAssertEqual(status, .pending)
    }

    func testDayCountsCompletedAndPendingSlots() throws {
        let slots = [TimeSlot(hour: 9, minute: 0), TimeSlot(hour: 15, minute: 0)]
        let task = try TestFixtures.task(slots: slots)
        let checkIn = try TestFixtures.checkIn(task: task, slot: slots[0], date: day)
        let counts = DaySummary.counts(tasks: [task], checkIns: [checkIn], on: day, calendar: TestFixtures.calendar)
        XCTAssertEqual(counts, DayCounts(completed: 1, pending: 1, total: 2))
    }
}
