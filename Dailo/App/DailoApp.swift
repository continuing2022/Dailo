import SwiftUI

@main
struct DailoApp: App {
    @UIApplicationDelegateAdaptor(DailoAppDelegate.self) private var appDelegate
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var store: Store
    @StateObject private var notificationCoordinator: NotificationCoordinator
    private let initialEditorArgument: String?
    private let shouldDumpNotifications: Bool

    init() {
        let options = AppLaunchOptions(arguments: ProcessInfo.processInfo.arguments)
        let isDemo = options.isDemo
        let provider: any NowProvider = isDemo
            ? FixedNowProvider(
                now: DemoData.now(hour: options.demoHour, minute: options.demoMinute)
            )
            : SystemNowProvider()
        let store = Store(nowProvider: provider, demoMode: isDemo)
        if options.isStress {
            store.replaceData(DemoData.makeStress())
            do {
                try store.save()
            } catch {
                print("Stress data save failed: \(error.localizedDescription)")
            }
        }
        let coordinator = NotificationCoordinator(store: store)
        _store = StateObject(wrappedValue: store)
        _notificationCoordinator = StateObject(wrappedValue: coordinator)
        initialEditorArgument = options.editorArgument
        shouldDumpNotifications = options.shouldDumpNotifications
        BackgroundRefreshManager.shared.configure {
            await coordinator.rescheduleNow()
            return true
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView(initialEditorArgument: initialEditorArgument)
                .environmentObject(store)
                .environmentObject(notificationCoordinator)
                .preferredColorScheme(.light)
                .task {
                    if shouldDumpNotifications {
                        await notificationCoordinator.prepareDebugAuthorization()
                    }
                    await notificationCoordinator.refreshAuthorization()
                    await notificationCoordinator.rescheduleNow()
                    notificationCoordinator.startDayBoundaryMonitoring()
                    if shouldDumpNotifications {
                        do {
                            try await Task.sleep(for: .seconds(NotificationBudget.debugDumpDelay))
                            await NotificationDebugExporter.dump()
                        } catch {
                            return
                        }
                    }
                }
                .onChange(of: scenePhase) { _, phase in
                    switch phase {
                    case .active:
                        Task {
                            await notificationCoordinator.refreshAuthorization()
                            await notificationCoordinator.rescheduleNow()
                        }
                        BackgroundRefreshManager.shared.submit()
                    case .background:
                        BackgroundRefreshManager.shared.submit()
                    case .inactive:
                        break
                    @unknown default:
                        break
                    }
                }
        }
    }
}

private struct AppLaunchOptions {
    let isDemo: Bool
    let editorArgument: String?
    let demoHour: Int
    let demoMinute: Int
    let isStress: Bool
    let shouldDumpNotifications: Bool

    init(arguments: [String]) {
        let notificationDebug = arguments.contains("--debug-notifications")
        isStress = arguments.contains("--stress=20x5")
        isDemo = arguments.contains("--demo-data") || isStress
        shouldDumpNotifications = arguments.contains("--dump-notifications")
            && (isDemo || notificationDebug)
        editorArgument = arguments
            .first { $0.hasPrefix("--open-sheet=") }
            .map { String($0.dropFirst("--open-sheet=".count)) }
        let time = arguments
            .first { $0.hasPrefix("--demo-now=") }
            .map { String($0.dropFirst("--demo-now=".count)) }
        let pieces = time?.split(separator: ":").compactMap { Int($0) } ?? []
        if pieces.count == 2,
           (0...23).contains(pieces[0]),
           (0...59).contains(pieces[1]) {
            demoHour = pieces[0]
            demoMinute = pieces[1]
        } else {
            demoHour = 14
            demoMinute = 20
        }
    }
}
