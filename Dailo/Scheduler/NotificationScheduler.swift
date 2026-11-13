import Foundation
import OSLog
import UserNotifications

@MainActor
final class NotificationScheduler: ReminderScheduling {
    private let center: UNUserNotificationCenter
    private let logger = Logger(subsystem: "com.dailo.app", category: "notifications")

    init(center: UNUserNotificationCenter = .current()) {
        self.center = center
    }

    func bootstrap() {
        let done = UNNotificationAction(
            identifier: NotificationBudget.doneActionIdentifier,
            title: "完成",
            options: [.authenticationRequired]
        )
        let snooze = UNNotificationAction(
            identifier: NotificationBudget.snoozeActionIdentifier,
            title: "稍后 10 分钟",
            options: []
        )
        let category = UNNotificationCategory(
            identifier: NotificationBudget.categoryIdentifier,
            actions: [done, snooze],
            intentIdentifiers: [],
            options: []
        )
        center.setNotificationCategories([category])
    }

    func reschedulePending(for data: DailoData, from now: Date) async throws {
        let settings = await center.notificationSettings()
        guard settings.authorizationStatus.allowsScheduling else {
            logger.info("Skipping notification scheduling without authorization")
            return
        }

        let pending = await center.pendingNotificationRequests()
        let appRequests = pending.filter { $0.identifier.hasPrefix(NotificationBudget.identifierPrefix) }
        let decision = NotificationReschedulePolicy.decide(
            pending: appRequests.map {
                PendingNotificationSnapshot(
                    identifier: $0.identifier,
                    fireDate: requestFireDate($0) ?? .distantFuture
                )
            }
        )
        center.removePendingNotificationRequests(withIdentifiers: decision.identifiersToRemove)

        let plans = NotificationPlanner.plan(
            tasks: data.tasks,
            checkIns: data.checkIns,
            now: now,
            limit: decision.regularCapacity
        )
        for plan in plans {
            try await center.add(request(for: plan))
        }
        logger.info("Scheduled \(plans.count) reminders and retained \(decision.retainedSnoozes.count) snoozes")
    }

    func scheduleSnooze(_ plan: SnoozePlan) async throws {
        let settings = await center.notificationSettings()
        guard settings.authorizationStatus.allowsScheduling else { return }
        let pending = await center.pendingNotificationRequests()
        let appRequests = pending
            .filter { $0.identifier.hasPrefix(NotificationBudget.identifierPrefix) }
            .sorted { (requestFireDate($0) ?? .distantFuture) < (requestFireDate($1) ?? .distantFuture) }
        if appRequests.count >= NotificationBudget.scheduledLimit {
            let requestToReplace = appRequests.last(where: {
                !$0.identifier.hasPrefix(NotificationBudget.snoozeIdentifierPrefix)
            }) ?? appRequests.last
            if let requestToReplace {
                center.removePendingNotificationRequests(withIdentifiers: [requestToReplace.identifier])
            }
        }
        try await center.add(snoozeRequest(for: plan))
    }

    func removeRemaining(taskID: UUID, dateKey: DateKey) async {
        let pending = await center.pendingNotificationRequests()
        let identifiers = pending.compactMap { request -> String? in
            guard let info = reminderInfo(from: request.content.userInfo),
                  info.taskID == taskID,
                  info.dateKey == dateKey else { return nil }
            return request.identifier
        }
        center.removePendingNotificationRequests(withIdentifiers: identifiers)
    }

    private func request(for plan: PlannedReminder) -> UNNotificationRequest {
        let content = content(title: plan.title, subtitle: plan.subtitle, userInfo: plan.userInfo)
        let components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: plan.fireDate)
        var matching = components
        matching.timeZone = .current
        let trigger = UNCalendarNotificationTrigger(dateMatching: matching, repeats: false)
        return UNNotificationRequest(identifier: plan.id, content: content, trigger: trigger)
    }

    private func snoozeRequest(for plan: SnoozePlan) -> UNNotificationRequest {
        let content = content(title: plan.title, subtitle: plan.subtitle, userInfo: plan.userInfo)
        let trigger = UNTimeIntervalNotificationTrigger(
            timeInterval: NotificationBudget.snoozeInterval,
            repeats: false
        )
        return UNNotificationRequest(identifier: plan.id, content: content, trigger: trigger)
    }

    private func content(
        title: String,
        subtitle: String,
        userInfo: [String: String]
    ) -> UNMutableNotificationContent {
        let content = UNMutableNotificationContent()
        content.title = title
        content.subtitle = subtitle
        content.sound = .default
        content.categoryIdentifier = NotificationBudget.categoryIdentifier
        content.userInfo = userInfo
        return content
    }

    private func requestFireDate(_ request: UNNotificationRequest) -> Date? {
        if let trigger = request.trigger as? UNCalendarNotificationTrigger {
            return trigger.nextTriggerDate()
        }
        if let trigger = request.trigger as? UNTimeIntervalNotificationTrigger {
            return trigger.nextTriggerDate()
        }
        return nil
    }
}

struct PendingNotificationSnapshot: Sendable, Equatable {
    let identifier: String
    let fireDate: Date
}

struct NotificationRescheduleDecision: Sendable, Equatable {
    let identifiersToRemove: [String]
    let retainedSnoozes: [PendingNotificationSnapshot]
    let regularCapacity: Int
}

enum NotificationReschedulePolicy {
    static func decide(
        pending: [PendingNotificationSnapshot]
    ) -> NotificationRescheduleDecision {
        let app = pending.filter { $0.identifier.hasPrefix(NotificationBudget.identifierPrefix) }
        let snoozes = app.filter { $0.identifier.hasPrefix(NotificationBudget.snoozeIdentifierPrefix) }
        let regular = app.filter { !$0.identifier.hasPrefix(NotificationBudget.snoozeIdentifierPrefix) }
        return NotificationRescheduleDecision(
            identifiersToRemove: regular.map(\.identifier),
            retainedSnoozes: snoozes,
            regularCapacity: max(0, NotificationBudget.scheduledLimit - snoozes.count)
        )
    }
}

extension UNAuthorizationStatus {
    var allowsScheduling: Bool {
        switch self {
        case .authorized, .provisional, .ephemeral: true
        case .notDetermined, .denied: false
        @unknown default: false
        }
    }
}

func reminderInfo(from userInfo: [AnyHashable: Any]) -> ReminderNotificationInfo? {
    let strings = userInfo.reduce(into: [String: String]()) { values, element in
        guard let key = element.key as? String, let value = element.value as? String else { return }
        values[key] = value
    }
    return ReminderNotificationInfo(userInfo: strings)
}
