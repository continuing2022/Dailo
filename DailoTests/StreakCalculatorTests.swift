import XCTest
@testable import Dailo

final class StreakCalculatorTests: XCTestCase {
    func testThreeConsecutiveCompletedDays() throws {
        let task = try TestFixtures.task()
        let records = try records(task: task, completedOffsets: [0, 1, 2])
        let summary = StreakCalculator.global(
            tasks: [task],
            checkIns: records,
            through: key(2),
            calendar: TestFixtures.calendar
        )
        XCTAssertEqual(summary, StreakSummary(current: 3, best: 3))
    }

    func testSkippedDayDoesNotBreakOrIncrement() throws {
        let skipped = key(1)
        let task = try TestFixtures.task(skips: [skipped])
        let records = try records(task: task, completedOffsets: [0, 2])
        let summary = StreakCalculator.global(
            tasks: [task],
            checkIns: records,
            through: key(2),
            calendar: TestFixtures.calendar
        )
        XCTAssertEqual(summary, StreakSummary(current: 2, best: 2))
    }

    func testMissedDayResetsCurrentToZero() throws {
        let task = try TestFixtures.task()
        let records = try records(task: task, completedOffsets: [0])
        let summary = StreakCalculator.global(
            tasks: [task],
            checkIns: records,
            through: key(1),
            calendar: TestFixtures.calendar
        )
        XCTAssertEqual(summary.current, 0)
    }

    func testBestStreakSurvivesBreak() throws {
        let task = try TestFixtures.task()
        let records = try records(task: task, completedOffsets: [0, 1, 3])
        let summary = StreakCalculator.global(
            tasks: [task],
            checkIns: records,
            through: key(3),
            calendar: TestFixtures.calendar
        )
        XCTAssertEqual(summary.current, 1)
        XCTAssertEqual(summary.best, 2)
    }

    func testDemoDataHasTwelveDayCurrentStreak() {
        let data = DemoData.make(calendar: TestFixtures.calendar)
        let today = DateKey(containing: DemoData.now(calendar: TestFixtures.calendar), calendar: TestFixtures.calendar)
        let summary = StreakCalculator.global(
            tasks: data.tasks,
            checkIns: data.checkIns,
            through: today.advanced(by: -1, calendar: TestFixtures.calendar),
            calendar: TestFixtures.calendar
        )
        XCTAssertEqual(summary.current, 12)
    }

    private func key(_ offset: Int) -> DateKey {
        DateKey(year: 2026, month: 11, day: 1).advanced(by: offset, calendar: TestFixtures.calendar)
    }

    private func records(task: ReminderTask, completedOffsets: [Int]) throws -> [CheckIn] {
        guard let slot = task.slots.first else { return [] }
        return try completedOffsets.map { try TestFixtures.checkIn(task: task, slot: slot, date: key($0)) }
    }
}
