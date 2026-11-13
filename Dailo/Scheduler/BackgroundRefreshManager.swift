import BackgroundTasks
import Foundation
import OSLog
import UIKit

@MainActor
final class BackgroundRefreshManager {
    static let shared = BackgroundRefreshManager()

    private let logger = Logger(subsystem: "com.dailo.app", category: "background-refresh")
    private var refreshHandler: (() async -> Bool)?
    private var isRegistered = false

    private init() {}

    func configure(refreshHandler: @escaping () async -> Bool) {
        self.refreshHandler = refreshHandler
    }

    func register() {
        guard !isRegistered else { return }
        isRegistered = BGTaskScheduler.shared.register(
            forTaskWithIdentifier: NotificationBudget.backgroundRefreshIdentifier,
            using: nil
        ) { task in
            guard let refreshTask = task as? BGAppRefreshTask else {
                task.setTaskCompleted(success: false)
                return
            }
            Task { @MainActor [weak self] in
                guard let self else {
                    refreshTask.setTaskCompleted(success: false)
                    return
                }
                self.submit()
                let success = await self.refreshHandler?() ?? false
                refreshTask.setTaskCompleted(success: success)
            }
        }
        if !isRegistered {
            logger.error("BGAppRefreshTask registration failed")
        }
    }

    func submit() {
        let request = BGAppRefreshTaskRequest(identifier: NotificationBudget.backgroundRefreshIdentifier)
        request.earliestBeginDate = Date().addingTimeInterval(NotificationBudget.backgroundRefreshInterval)
        do {
            try BGTaskScheduler.shared.submit(request)
        } catch {
            logger.error("BGAppRefreshTask submit failed: \(error.localizedDescription)")
        }
    }
}

@MainActor
final class DailoAppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        BackgroundRefreshManager.shared.register()
        return true
    }

    func applicationDidEnterBackground(_ application: UIApplication) {
        BackgroundRefreshManager.shared.submit()
    }
}
