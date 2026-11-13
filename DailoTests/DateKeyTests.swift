import XCTest
@testable import Dailo

final class DateKeyTests: XCTestCase {
    func testBeforeFourBelongsToPreviousDay() throws {
        let value = DateKey(containing: try TestFixtures.date(2026, 11, 13, 3, 59), calendar: TestFixtures.calendar)
        XCTAssertEqual(value, DateKey(year: 2026, month: 11, day: 12))
    }

    func testFourBelongsToCurrentDay() throws {
        let value = DateKey(containing: try TestFixtures.date(2026, 11, 13, 4, 0), calendar: TestFixtures.calendar)
        XCTAssertEqual(value, DateKey(year: 2026, month: 11, day: 13))
    }

    func testBoundaryCrossesMonth() throws {
        let value = DateKey(containing: try TestFixtures.date(2026, 3, 1, 2, 0), calendar: TestFixtures.calendar)
        XCTAssertEqual(value, DateKey(year: 2026, month: 2, day: 28))
    }

    func testBoundaryCrossesYear() throws {
        let value = DateKey(containing: try TestFixtures.date(2027, 1, 1, 1, 0), calendar: TestFixtures.calendar)
        XCTAssertEqual(value, DateKey(year: 2026, month: 12, day: 31))
    }

    func testAdvancedHandlesLeapYear() {
        let value = DateKey(year: 2028, month: 2, day: 28).advanced(by: 1, calendar: TestFixtures.calendar)
        XCTAssertEqual(value, DateKey(year: 2028, month: 2, day: 29))
    }

    func testAdvancedAndComparison() {
        let start = DateKey(year: 2026, month: 12, day: 31)
        let next = start.advanced(by: 1, calendar: TestFixtures.calendar)
        XCTAssertEqual(next, DateKey(year: 2027, month: 1, day: 1))
        XCTAssertTrue(start.isBefore(next))
        XCTAssertTrue(next.isAfter(start))
    }

    func testCodableUsesDateString() throws {
        let data = try JSONEncoder().encode(DateKey(year: 2026, month: 11, day: 13))
        XCTAssertEqual(String(data: data, encoding: .utf8), "\"2026-11-13\"")
    }
}
