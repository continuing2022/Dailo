import XCTest
@testable import Dailo

final class TaskSummaryFormatterTests: XCTestCase {
    func testDailyMultipleTimesSummary() throws {
        let task = try TestFixtures.task(
            title: "喝水",
            slots: [
                TimeSlot(hour: 9, minute: 0),
                TimeSlot(hour: 15, minute: 30),
                TimeSlot(hour: 21, minute: 0)
            ]
        )
        XCTAssertEqual(TaskSummaryFormatter.summary(for: task), "每天 · 09:00、15:30、21:00")
    }

    func testOnceSummaryContainsDate() throws {
        let task = try TestFixtures.task(
            rule: .once(DateKey(year: 2026, month: 11, day: 20)),
            slots: [TimeSlot(hour: 20, minute: 0)]
        )
        XCTAssertEqual(TaskSummaryFormatter.summary(for: task), "仅一次 · 11月20日 · 20:00")
    }
}
