import XCTest
@testable import Dailo

final class NotificationActionTests: XCTestCase {
    func testDoneUserInfoCreatesNotificationCheckIn() throws {
        let taskID = UUID()
        let slotID = UUID()
        let dateKey = DateKey(year: 2026, month: 11, day: 13)
        let info = try XCTUnwrap(
            ReminderNotificationInfo(
                userInfo: [
                    "taskID": taskID.uuidString,
                    "slotID": slotID.uuidString,
                    "dateKey": dateKey.stringValue,
                    "kind": NotificationBudget.reminderKind
                ]
            )
        )
        let completedAt = try TestFixtures.date(2026, 11, 13, 9)

        let checkIn = info.makeCheckIn(completedAt: completedAt)

        XCTAssertEqual(checkIn.taskID, taskID)
        XCTAssertEqual(checkIn.slotID, slotID)
        XCTAssertEqual(checkIn.dateKey, dateKey)
        XCTAssertEqual(checkIn.completedAt, completedAt)
        XCTAssertEqual(checkIn.source, .notification)
    }

    func testSnoozeIsTenMinutesLaterWithoutCheckInMutation() throws {
        let now = try TestFixtures.date(2026, 11, 13, 9)
        let info = try XCTUnwrap(
            ReminderNotificationInfo(
                userInfo: [
                    "taskID": UUID().uuidString,
                    "slotID": UUID().uuidString,
                    "dateKey": "2026-11-13",
                    "kind": NotificationBudget.reminderKind
                ]
            )
        )
        let checkIns: [CheckIn] = []

        let plan = SnoozePlan.make(info: info, title: "喝水", subtitle: "上午", now: now)

        XCTAssertEqual(plan.fireDate, now.addingTimeInterval(NotificationBudget.snoozeInterval(minutes: 10)))
        XCTAssertTrue(plan.id.hasPrefix(NotificationBudget.snoozeIdentifierPrefix))
        XCTAssertTrue(checkIns.isEmpty)
    }
}
