import Foundation
import OSLog
import UserNotifications

@MainActor
final class NotificationScheduler: ReminderScheduling {
    private var pendingReschedule: (DailoData, Date)?
    private var isRescheduling = false
    private(set) var appSettings = AppSettings()
    private let center: UNUserNotificationCenter
    private let logger = Logger(subsystem: "com.dailo.app", category: "notifications")

    init(center: UNUserNotificationCenter = .current()) {
        self.center = center
    }

    func configure(settings: AppSettings) {
        appSettings = settings
        bootstrap()
    }

    func bootstrap() {
        let done = UNNotificationAction(
            identifier: NotificationBudget.doneActionIdentifier,
            title: "完成",
            options: [.authenticationRequired]
        )
        let snooze = UNNotificationAction(
            identifier: NotificationBudget.snoozeActionIdentifier,
            title: "稍后 \(appSettings.snoozeMinutes) 分钟",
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
        pendingReschedule = (data, now)
        guard !isRescheduling else { return }
        isRescheduling = true
        defer { isRescheduling = false }
        while let (latestData, latestNow) = pendingReschedule {
            pendingReschedule = nil
            try await rebuildPending(for: latestData, from: latestNow)
        }
    }

    private func rebuildPending(for data: DailoData, from now: Date) async throws {
        let pending = await center.pendingNotificationRequests()
        let appRequests = pending.filter { $0.identifier.hasPrefix(NotificationBudget.identifierPrefix) }
        let staleSnoozes = appRequests.filter { request in
            guard request.identifier.hasPrefix(NotificationBudget.snoozeIdentifierPrefix) else { return false }
            guard let info = reminderInfo(from: request.content.userInfo),
                  let task = data.tasks.first(where: { $0.id == info.taskID }) else { return true }
            return task.isArchived || !task.occurringSlots(on: info.dateKey).contains { $0.id == info.slotID }
                || data.checkIns.contains { $0.matches(taskID: info.taskID, slotID: info.slotID, dateKey: info.dateKey) }
        }
        let staleIDs = Set(staleSnoozes.map(\.identifier))
        center.removePendingNotificationRequests(withIdentifiers: Array(staleIDs))
        let decision = NotificationReschedulePolicy.decide(
            pending: appRequests.filter { !staleIDs.contains($0.identifier) }.map {
                PendingNotificationSnapshot(
                    identifier: $0.identifier,
                    fireDate: requestFireDate($0) ?? .distantFuture
                )
            }
        )
        center.removePendingNotificationRequests(withIdentifiers: decision.identifiersToRemove)

        let authorization = await center.notificationSettings()
        guard authorization.authorizationStatus.allowsScheduling else { return }
        let plans = NotificationPlanner.plan(
            tasks: data.tasks,
            checkIns: data.checkIns,
            now: now,
            limit: decision.regularCapacity
        )
        for plan in plans {
            try await center.add(request(for: plan))
        }
        try await scheduleSummary(data: data, now: now)
        logger.info("Scheduled \(plans.count) reminders and retained \(decision.retainedSnoozes.count) snoozes")
    }

    func scheduleSnooze(_ plan: SnoozePlan) async throws {
        let settings = await center.notificationSettings()
        guard settings.authorizationStatus.allowsScheduling else { return }
        let pending = await center.pendingNotificationRequests()
        let appRequests = pending
            .filter { $0.identifier.hasPrefix(NotificationBudget.identifierPrefix)
                && $0.identifier != NotificationBudget.summaryIdentifier }
            .sorted { (requestFireDate($0) ?? .distantFuture) < (requestFireDate($1) ?? .distantFuture) }
        if appRequests.count >= NotificationBudget.scheduledLimit {
            let requestToReplace = appRequests.last(where: {
                !$0.identifier.hasPrefix(NotificationBudget.snoozeIdentifierPrefix)
                    && $0.identifier != NotificationBudget.summaryIdentifier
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

    private func scheduleSummary(data: DailoData, now: Date) async throws {
        if let request = summaryRequest(data: data, now: now) { try await center.add(request) }
    }

    func summaryRequest(data: DailoData, now: Date) -> UNNotificationRequest? {
        guard appSettings.dailySummaryEnabled, !data.tasks.isEmpty,
              let fireDate = Calendar.current.nextDate(
                  after: now, matching: DateComponents(hour: NotificationBudget.summaryHour), matchingPolicy: .nextTime
              ) else { return nil }
        let counts = DaySummary.counts(
            tasks: data.tasks, checkIns: data.checkIns, on: DateKey(containing: fireDate)
        )
        let content = UNMutableNotificationContent()
        content.title = "每日总结"
        content.body = "今天还有 \(counts.pending) 件没做"
        content.sound = appSettings.soundEnabled ? .default : nil
        let components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: fireDate)
        return UNNotificationRequest(
            identifier: NotificationBudget.summaryIdentifier, content: content,
            trigger: UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        )
    }

    func request(for plan: PlannedReminder) -> UNNotificationRequest {
        let content = content(title: plan.title, subtitle: plan.subtitle, userInfo: plan.userInfo)
        let components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: plan.fireDate)
        var matching = components
        matching.timeZone = .current
        let trigger = UNCalendarNotificationTrigger(dateMatching: matching, repeats: false)
        return UNNotificationRequest(identifier: plan.id, content: content, trigger: trigger)
    }

    func snoozeRequest(for plan: SnoozePlan, now: Date = Date()) -> UNNotificationRequest {
        let content = content(title: plan.title, subtitle: plan.subtitle, userInfo: plan.userInfo)
        let trigger = UNTimeIntervalNotificationTrigger(
            timeInterval: max(1, plan.fireDate.timeIntervalSince(now)),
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
        content.sound = appSettings.soundEnabled ? .default : nil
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
