import Combine
import Foundation
import OSLog
import UserNotifications

enum NotificationPermissionState: Sendable, Equatable {
    case unknown
    case enabled
    case denied
}

@MainActor
final class NotificationCoordinator: NSObject, ObservableObject, UNUserNotificationCenterDelegate {
    @Published private(set) var permissionState: NotificationPermissionState = .unknown

    private let store: Store
    private let scheduler: NotificationScheduler
    private let center: UNUserNotificationCenter
    private let logger = Logger(subsystem: "com.dailo.app", category: "notifications")
    private var debounceTask: Task<Void, Never>?
    private var dayBoundaryTask: Task<Void, Never>?

    init(
        store: Store,
        scheduler: NotificationScheduler = NotificationScheduler(),
        center: UNUserNotificationCenter = .current(),
        enabled: Bool = true
    ) {
        self.store = store
        self.scheduler = scheduler
        self.center = center
        super.init()
        guard enabled else { return }
        center.delegate = self
        scheduler.bootstrap()
        store.configureNotificationHooks(
            onMutation: { [weak self] in self?.rescheduleDebounced() },
            onFirstTaskSaved: { [weak self] in self?.requestAfterFirstTaskSave() }
        )
    }

    func refreshAuthorization() async {
        let settings = await center.notificationSettings()
        permissionState = Self.permissionState(for: settings.authorizationStatus)
    }

    func requestAfterFirstTaskSave() {
        Task { [weak self] in
            guard let self else { return }
            let settings = await center.notificationSettings()
            if settings.authorizationStatus == .notDetermined {
                do {
                    _ = try await center.requestAuthorization(options: [.alert, .sound])
                } catch {
                    logger.error("Notification authorization failed: \(error.localizedDescription)")
                }
            }
            await refreshAuthorization()
            await rescheduleNow()
        }
    }

    func prepareDebugAuthorization() async {
        let settings = await center.notificationSettings()
        guard settings.authorizationStatus == .notDetermined else {
            await refreshAuthorization()
            return
        }
        do {
            _ = try await center.requestAuthorization(options: [.alert, .sound, .provisional])
        } catch {
            logger.error("Debug notification authorization failed: \(error.localizedDescription)")
        }
        await refreshAuthorization()
    }

    func rescheduleDebounced() {
        debounceTask?.cancel()
        debounceTask = Task { [weak self] in
            do {
                try await Task.sleep(for: .seconds(NotificationBudget.debounceInterval))
                guard !Task.isCancelled else { return }
                await self?.rescheduleNow()
            } catch {
                return
            }
        }
    }

    func rescheduleNow() async {
        do {
            try await scheduler.reschedulePending(for: store.data, from: store.now)
        } catch {
            logger.error("Notification reschedule failed: \(error.localizedDescription)")
        }
    }

    func startDayBoundaryMonitoring() {
        guard dayBoundaryTask == nil else { return }
        dayBoundaryTask = Task { [weak self] in
            while !Task.isCancelled {
                let now = Date()
                let calendar = Calendar.current
                guard let nextBoundary = calendar.nextDate(
                    after: now,
                    matching: DateComponents(hour: NotificationBudget.dayBoundaryHour),
                    matchingPolicy: .nextTime
                ) else { return }
                do {
                    try await Task.sleep(for: .seconds(max(1, nextBoundary.timeIntervalSince(now))))
                } catch {
                    return
                }
                self?.store.refreshWidget()
                await self?.rescheduleNow()
            }
        }
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        await rescheduleNow()
        return [.banner, .sound]
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse
    ) async {
        let info = reminderInfo(from: response.notification.request.content.userInfo)
        let actionIdentifier = response.actionIdentifier
        let title = response.notification.request.content.title
        let subtitle = response.notification.request.content.subtitle
        await handleResponse(
            actionIdentifier: actionIdentifier,
            info: info,
            title: title,
            subtitle: subtitle
        )
    }

    private func handleResponse(
        actionIdentifier: String,
        info: ReminderNotificationInfo?,
        title: String,
        subtitle: String
    ) async {
        guard let info else {
            await rescheduleNow()
            return
        }
        switch actionIdentifier {
        case NotificationBudget.doneActionIdentifier:
            do {
                _ = try store.checkIn(
                    taskID: info.taskID,
                    slotID: info.slotID,
                    dateKey: info.dateKey,
                    completedAt: store.now,
                    source: .notification
                )
                await rescheduleNow()
                await scheduler.removeRemaining(taskID: info.taskID, dateKey: info.dateKey)
            } catch {
                logger.error("Notification check-in failed: \(error.localizedDescription)")
            }
        case NotificationBudget.snoozeActionIdentifier:
            let plan = SnoozePlan.make(
                info: info,
                title: title,
                subtitle: subtitle,
                now: store.now
            )
            do {
                try await scheduler.scheduleSnooze(plan)
            } catch {
                logger.error("Snooze scheduling failed: \(error.localizedDescription)")
            }
        default:
            await rescheduleNow()
        }
    }

    private static func permissionState(for status: UNAuthorizationStatus) -> NotificationPermissionState {
        if status.allowsScheduling { return .enabled }
        return status == .denied ? .denied : .unknown
    }
}
