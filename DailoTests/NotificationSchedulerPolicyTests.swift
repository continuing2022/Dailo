import XCTest
@testable import Dailo

final class NotificationSchedulerPolicyTests: XCTestCase {
    func testRescheduleRetainsSnoozeWithOriginalFireDate() throws {
        let fireDate = try TestFixtures.date(2026, 11, 13, 9, 10)
        let snooze = PendingNotificationSnapshot(
            identifier: "\(NotificationBudget.snoozeIdentifierPrefix)fixed",
            fireDate: fireDate
        )
        let regular = PendingNotificationSnapshot(
            identifier: "\(NotificationBudget.identifierPrefix)regular",
            fireDate: fireDate.addingTimeInterval(60)
        )

        let decision = NotificationReschedulePolicy.decide(pending: [snooze, regular])

        XCTAssertEqual(decision.identifiersToRemove, [regular.identifier])
        XCTAssertEqual(decision.retainedSnoozes, [snooze])
        XCTAssertEqual(decision.retainedSnoozes.first?.fireDate, fireDate)
        XCTAssertEqual(decision.regularCapacity, NotificationBudget.scheduledLimit - 1)
    }
}
