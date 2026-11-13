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

    @Published private(set) var badgeAllowed = false
    private let settingsStore: SettingsStore
    private var requestingAuthorization = false
    private let store: Store
    private let scheduler: NotificationScheduler
    private let center: UNUserNotificationCenter
    private let logger = Logger(subsystem: "com.dailo.app", category: "notifications")
    private var debounceTask: Task<Void, Never>?

    init(
        store: Store,
        settingsStore: SettingsStore? = nil,
        scheduler: NotificationScheduler = NotificationScheduler(),
        center: UNUserNotificationCenter = .current(),
        enabled: Bool = true
    ) {
        self.settingsStore = settingsStore ?? SettingsStore(
            storageURL: store.storageURL.deletingLastPathComponent().appendingPathComponent("settings.json")
        )
        self.store = store
        self.scheduler = scheduler
        self.center = center
        super.init()
        guard enabled else { return }
        center.delegate = self
        scheduler.configure(settings: self.settingsStore.settings)
        store.configureNotificationHooks(
            onMutation: { [weak self] in self?.rescheduleDebounced() },
            onFirstTaskSaved: { [weak self] in self?.requestAfterFirstTaskSave() }
        )
    }

    func refreshAuthorization() async {
        let settings = await center.notificationSettings()
        permissionState = Self.permissionState(for: settings.authorizationStatus)
        badgeAllowed = settings.badgeSetting == .enabled
    }

    func requestAfterFirstTaskSave() {
        guard !requestingAuthorization else { return }
        requestingAuthorization = true
        Task { [weak self] in
            guard let self else { return }
            defer { requestingAuthorization = false }
            let settings = await center.notificationSettings()
            if settings.authorizationStatus == .notDetermined {
                do {
                    _ = try await center.requestAuthorization(options: authorizationOptions)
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
            _ = try await center.requestAuthorization(options: authorizationOptions.union(.provisional))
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
        scheduler.configure(settings: settingsStore.settings)
        await updateBadge()
        do {
            try await scheduler.reschedulePending(for: store.data, from: store.now)
        } catch {
            logger.error("Notification reschedule failed: \(error.localizedDescription)")
        }
    }

    private var authorizationOptions: UNAuthorizationOptions {
        var options: UNAuthorizationOptions = [.alert, .sound]
        if settingsStore.settings.badgeEnabled { options.insert(.badge) }
        return options
    }

    func settingsDidChange() async {
        scheduler.configure(settings: settingsStore.settings)
        await refreshAuthorization()
        await rescheduleNow()
    }

    private func updateBadge() async {
        let remaining = DaySummary.counts(
            tasks: store.data.tasks, checkIns: store.data.checkIns, on: DateKey(containing: store.now)
        ).pending
        do {
            try await center.setBadgeCount(settingsStore.settings.badgeEnabled ? remaining : 0)
        } catch {
            logger.error("Badge update failed: \(error.localizedDescription)")
        }
    }

    var presentationOptions: UNNotificationPresentationOptions {
        settingsStore.settings.soundEnabled ? [.banner, .sound] : [.banner]
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        await rescheduleNow()
        return await presentationOptions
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

    func handleResponse(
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
                now: store.now,
                minutes: settingsStore.settings.snoozeMinutes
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
