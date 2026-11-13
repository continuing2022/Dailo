import XCTest
@testable import Dailo

final class StatsCalculatorTests: XCTestCase {
    func testHeatmapIsEightMondayToSundayColumnsAndLeavesFutureEmpty() throws {
        let today = DateKey(year: 2026, month: 11, day: 13)
        let days = StatsCalculator.heatmap(data: .empty, today: today, calendar: TestFixtures.calendar)

        XCTAssertEqual(days.count, 56)
        XCTAssertEqual(days.first?.dateKey.weekday(calendar: TestFixtures.calendar), .monday)
        XCTAssertEqual(days[6].dateKey.weekday(calendar: TestFixtures.calendar), .sunday)
        XCTAssertTrue(days.filter { $0.dateKey > today }.allSatisfy(\.isFuture))
    }

    func testTaskRatesUseCompletedDaysOverScheduledNonSkippedDays() throws {
        let today = DateKey(year: 2026, month: 11, day: 13)
        let slot = TimeSlot(hour: 9, minute: 0)
        var task = try TestFixtures.task(slots: [slot], skips: [today.advanced(by: -1, calendar: TestFixtures.calendar)])
        task.createdAt = try TestFixtures.date(2026, 11, 11)
        let completedDate = today.advanced(by: -2, calendar: TestFixtures.calendar)
        let checkIn = try TestFixtures.checkIn(task: task, slot: slot, date: completedDate)

        let rates = StatsCalculator.taskRates(
            data: DailoData(tasks: [task], checkIns: [checkIn]),
            today: today,
            calendar: TestFixtures.calendar
        )

        let rate = try XCTUnwrap(rates.first)
        XCTAssertEqual(rate.scheduledDays, 2)
        XCTAssertEqual(rate.completedDays, 1)
        XCTAssertEqual(rate.ratio, 0.5)
    }

    func testTaskRatesSortDescending() throws {
        let today = DateKey(year: 2026, month: 11, day: 13)
        let first = try TestFixtures.task(title: "完成")
        let second = try TestFixtures.task(title: "未完成")
        let record = try TestFixtures.checkIn(task: first, slot: first.slots[0], date: today)

        let rates = StatsCalculator.taskRates(
            data: DailoData(tasks: [second, first], checkIns: [record]),
            today: today,
            calendar: TestFixtures.calendar
        )

        XCTAssertEqual(rates.map { $0.task.title }, ["完成", "未完成"])
    }

    func testDemoHeatmapContainsAllFiveVisualLevels() {
        let today = DateKey(year: 2026, month: 11, day: 13)
        let ratios = StatsCalculator.heatmap(
            data: DemoData.make(calendar: TestFixtures.calendar),
            today: today,
            calendar: TestFixtures.calendar
        ).filter { !$0.isFuture }.map(\.ratio)

        XCTAssertTrue(ratios.contains { $0 == 0 })
        XCTAssertTrue(ratios.contains { $0 > 0 && $0 < 0.3 })
        XCTAssertTrue(ratios.contains { $0 >= 0.3 && $0 < 0.6 })
        XCTAssertTrue(ratios.contains { $0 >= 0.6 && $0 < 1 })
        XCTAssertTrue(ratios.contains { $0 == 1 })
    }
}
