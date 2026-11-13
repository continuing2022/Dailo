import XCTest
@testable import Dailo

final class StreakCalculatorTests: XCTestCase {
    func testCompletedSkipCompletedProducesFourDayGlobalStreak() throws {
        var task = try TestFixtures.task()
        task.skips = [key(3)]
        let records = try records(task: task, offsets: [0, 1, 2, 4])

        let streak = StreakCalculator.globalStreak(
            tasks: [task], checkIns: records, asOf: key(4), calendar: TestFixtures.calendar
        )

        XCTAssertEqual(streak, 4)
    }

    func testPartialTaskOnFourthDayResetsGlobalStreak() throws {
        let slots = [TimeSlot(hour: 9, minute: 0), TimeSlot(hour: 18, minute: 0)]
        let task = try TestFixtures.task(slots: slots)
        var records = try fullDayRecords(task: task, offsets: [0, 1, 2])
        records.append(try TestFixtures.checkIn(task: task, slot: slots[0], date: key(3)))

        let streak = StreakCalculator.globalStreak(
            tasks: [task], checkIns: records, asOf: key(3), calendar: TestFixtures.calendar
        )

        XCTAssertEqual(streak, 0)
    }

    func testAllTasksSkippedIsNeutral() throws {
        var first = try TestFixtures.task(title: "一")
        var second = try TestFixtures.task(title: "二")
        first.skips = [key(3)]
        second.skips = [key(3)]
        let records = try records(task: first, offsets: [0, 1, 2])
            + records(task: second, offsets: [0, 1, 2])

        let streak = StreakCalculator.globalStreak(
            tasks: [first, second], checkIns: records, asOf: key(3), calendar: TestFixtures.calendar
        )

        XCTAssertEqual(streak, 3)
    }

    func testDayWithoutAnyScheduleIsNeutral() throws {
        let task = try TestFixtures.task(rule: .once(key(0)))
        let records = try records(task: task, offsets: [0])

        let streak = StreakCalculator.globalStreak(
            tasks: [task], checkIns: records, asOf: key(1), calendar: TestFixtures.calendar
        )

        XCTAssertEqual(streak, 1)
    }

    func testTaskStreakRequiresEverySlotAndIgnoresSkip() throws {
        let slots = [TimeSlot(hour: 9, minute: 0), TimeSlot(hour: 18, minute: 0)]
        var task = try TestFixtures.task(slots: slots, skips: [key(1)])
        task.skips = [key(1)]
        let records = try fullDayRecords(task: task, offsets: [0, 2])

        XCTAssertEqual(
            StreakCalculator.taskStreak(
                task: task, checkIns: records, asOf: key(2), calendar: TestFixtures.calendar
            ),
            2
        )
    }

    func testCheckInDateKeysRespectFourAMBoundary() throws {
        let before = DateKey(
            containing: try TestFixtures.date(2026, 11, 13, 3, 59),
            calendar: TestFixtures.calendar
        )
        let atBoundary = DateKey(
            containing: try TestFixtures.date(2026, 11, 13, 4, 0),
            calendar: TestFixtures.calendar
        )

        XCTAssertEqual(before, DateKey(year: 2026, month: 11, day: 12))
        XCTAssertEqual(atBoundary, DateKey(year: 2026, month: 11, day: 13))
    }

    func testBestRecordSurvivesBreak() throws {
        let task = try TestFixtures.task()
        var data = DailoData(tasks: [task], checkIns: try records(task: task, offsets: [0, 1, 2]))
        StreakRecorder.observe(data: &data, today: key(2), calendar: TestFixtures.calendar)
        XCTAssertEqual(data.stats.bestStreak, 3)

        StreakRecorder.observe(data: &data, today: key(4), calendar: TestFixtures.calendar)

        XCTAssertEqual(data.stats.bestStreak, 3)
        XCTAssertEqual(data.stats.bestStreakDate, key(2))
    }

    func testRecentEightWeekSequenceCrossesYearAndContainsFiftySixDays() {
        let end = DateKey(year: 2027, month: 1, day: 10)
        let dates = StatsCalculator.recentDates(through: end, calendar: TestFixtures.calendar)

        XCTAssertEqual(dates.count, 56)
        XCTAssertEqual(dates.first, DateKey(year: 2026, month: 11, day: 16))
        XCTAssertEqual(dates.last, end)
        XCTAssertEqual(Set(dates).count, 56)
    }

    private func key(_ offset: Int) -> DateKey {
        DateKey(year: 2026, month: 11, day: 1).advanced(by: offset, calendar: TestFixtures.calendar)
    }

    private func records(task: ReminderTask, offsets: [Int]) throws -> [CheckIn] {
        guard let slot = task.slots.first else { return [] }
        return try offsets.map { try TestFixtures.checkIn(task: task, slot: slot, date: key($0)) }
    }

    private func fullDayRecords(task: ReminderTask, offsets: [Int]) throws -> [CheckIn] {
        try offsets.flatMap { offset in
            try task.slots.map { try TestFixtures.checkIn(task: task, slot: $0, date: key(offset)) }
        }
    }
}
