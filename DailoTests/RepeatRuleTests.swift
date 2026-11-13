import XCTest
@testable import Dailo

final class RepeatRuleTests: XCTestCase {
    func testCalendarWeekdayConversionAtSundayMondayBoundary() {
        XCTAssertEqual(Weekday(calendarValue: 1), .sunday)
        XCTAssertEqual(Weekday.sunday.calendarValue, 1)
        XCTAssertEqual(Weekday(calendarValue: 2), .monday)
        XCTAssertEqual(Weekday.monday.calendarValue, 2)
        XCTAssertEqual(DateKey(year: 2026, month: 11, day: 15).weekday(calendar: TestFixtures.calendar), .sunday)
        XCTAssertEqual(DateKey(year: 2026, month: 11, day: 16).weekday(calendar: TestFixtures.calendar), .monday)
    }

    func testDailyOccursEveryDay() {
        XCTAssertTrue(RepeatRule.daily.occurs(on: DateKey(year: 2026, month: 11, day: 14), calendar: TestFixtures.calendar))
    }

    func testWeekdaysSkipsWeekend() {
        XCTAssertTrue(RepeatRule.weekdays.occurs(on: DateKey(year: 2026, month: 11, day: 13), calendar: TestFixtures.calendar))
        XCTAssertFalse(RepeatRule.weekdays.occurs(on: DateKey(year: 2026, month: 11, day: 14), calendar: TestFixtures.calendar))
    }

    func testCustomOccursOnlyOnSelectedDays() {
        let rule = RepeatRule.custom([.monday, .wednesday, .friday])
        XCTAssertTrue(rule.occurs(on: DateKey(year: 2026, month: 11, day: 13), calendar: TestFixtures.calendar))
        XCTAssertFalse(rule.occurs(on: DateKey(year: 2026, month: 11, day: 12), calendar: TestFixtures.calendar))
    }

    func testOnceOccursOnlyOnExactDate() {
        let date = DateKey(year: 2026, month: 11, day: 13)
        let rule = RepeatRule.once(date)
        XCTAssertTrue(rule.occurs(on: date, calendar: TestFixtures.calendar))
        XCTAssertFalse(rule.occurs(on: date.advanced(by: 1, calendar: TestFixtures.calendar), calendar: TestFixtures.calendar))
    }

    func testSkipSuppressesOccurrence() throws {
        let date = DateKey(year: 2026, month: 11, day: 13)
        let task = try TestFixtures.task(skips: [date])
        XCTAssertTrue(task.occurringSlots(on: date, calendar: TestFixtures.calendar).isEmpty)
    }
}
