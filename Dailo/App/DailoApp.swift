import SwiftUI
import Combine

@main
struct DailoApp: App {
    @UIApplicationDelegateAdaptor(DailoAppDelegate.self) private var appDelegate
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var settingsStore: SettingsStore
    private let clock = Timer.publish(every: DailoMetrics.clockTickInterval, on: .main, in: .common).autoconnect()
    @StateObject private var store: Store
    @StateObject private var notificationCoordinator: NotificationCoordinator
    private let initialEditorArgument: String?
    private let initialTab: AppTab
    private let shouldDumpNotifications: Bool
    private let widgetPreview: WidgetPreviewSize?
    private let shouldRunNotifications: Bool

    init() {
        let options = AppLaunchOptions(arguments: ProcessInfo.processInfo.arguments)
        let isDemo = options.isDemo
        let provider: any NowProvider = isDemo
            ? FixedNowProvider(
                now: DemoData.now(hour: options.demoHour, minute: options.demoMinute)
            )
            : SystemNowProvider()
        let storageURL = options.uiTestReset ? options.prepareUITestStorage() : nil
        let store = Store(storageURL: storageURL, nowProvider: provider, demoMode: isDemo)
        if options.uiTestSeedHabit {
            let task = ReminderTask(
                title: "晨间散步",
                iconName: "figure.walk",
                colorName: .peach,
                sortIndex: 0,
                repeat: .daily,
                slots: [TimeSlot(hour: 9, minute: 0)],
                createdAt: provider.now
            )
            store.replaceData(DailoData(tasks: [task]))
            do {
                try store.save()
            } catch {
                print("UI test seed failed: \(error.localizedDescription)")
            }
        }
        if options.isStress {
            store.replaceData(DemoData.makeStress())
            do {
                try store.save()
            } catch {
                print("Stress data save failed: \(error.localizedDescription)")
            }
        }
        let settingsStore = SettingsStore(
            storageURL: store.storageURL.deletingLastPathComponent().appendingPathComponent("settings.json")
        )
        let coordinator = NotificationCoordinator(store: store, settingsStore: settingsStore, enabled: !isDemo || options.isStress)
        _settingsStore = StateObject(wrappedValue: settingsStore)
        _store = StateObject(wrappedValue: store)
        _notificationCoordinator = StateObject(wrappedValue: coordinator)
        initialEditorArgument = options.editorArgument
        initialTab = options.initialTab
        shouldDumpNotifications = options.shouldDumpNotifications
        widgetPreview = options.widgetPreview
        shouldRunNotifications = !isDemo || options.isStress
        BackgroundRefreshManager.shared.configure {
            await coordinator.rescheduleNow()
            return true
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView(
                initialEditorArgument: initialEditorArgument,
                initialTab: initialTab,
                widgetPreview: widgetPreview
            )
                .environmentObject(settingsStore)
                .environmentObject(store)
                .environmentObject(notificationCoordinator)
                .preferredColorScheme(.light)
                .task {
                    guard shouldRunNotifications else { return }
                    if shouldDumpNotifications {
                        await notificationCoordinator.prepareDebugAuthorization()
                    }
                    await notificationCoordinator.refreshAuthorization()
                    await notificationCoordinator.rescheduleNow()
                    if shouldDumpNotifications {
                        do {
                            try await Task.sleep(for: .seconds(NotificationBudget.debugDumpDelay))
                            await NotificationDebugExporter.dump()
                            if ProcessInfo.processInfo.arguments.contains("--verify-notification-removal") {
                                await NotificationAcceptance.run(store: store, coordinator: notificationCoordinator)
                            }
                        } catch {
                            return
                        }
                    }
                }
                .onReceive(clock) { _ in
                    if scenePhase == .active { store.clockTick() }
                }
                .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in
                    store.clockTick()
                }
                .onChange(of: scenePhase) { _, phase in
                    switch phase {
                    case .active:
                        store.reloadIfChangedExternally()
                        store.clockTick()
                        if shouldRunNotifications {
                            Task {
                                await notificationCoordinator.refreshAuthorization()
                                await notificationCoordinator.rescheduleNow()
                            }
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
    let initialTab: AppTab
    let uiTestReset: Bool
    let uiTestSeedHabit: Bool
    let widgetPreview: WidgetPreviewSize?

    init(arguments: [String]) {
        let notificationDebug = arguments.contains("--debug-notifications")
        isStress = arguments.contains("--stress=20x5")
        let preview = arguments
            .first { $0.hasPrefix("--widget-preview=") }
            .flatMap { WidgetPreviewSize(rawValue: String($0.dropFirst("--widget-preview=".count))) }
        widgetPreview = preview
        isDemo = arguments.contains("--demo-data") || isStress || preview != nil
        uiTestReset = arguments.contains("--ui-test-reset")
        uiTestSeedHabit = arguments.contains("--ui-test-seed=habit")
        let tab = arguments.first { $0.hasPrefix("--tab=") }.map { String($0.dropFirst("--tab=".count)) }
        switch tab {
        case "tasks": initialTab = .tasks
        case "stats": initialTab = .stats
        case "settings": initialTab = .settings
        default: initialTab = .today
        }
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

    func prepareUITestStorage(fileManager: FileManager = .default) -> URL {
        let directory = fileManager.temporaryDirectory.appendingPathComponent("ui-test", isDirectory: true)
        do {
            if fileManager.fileExists(atPath: directory.path) {
                try fileManager.removeItem(at: directory)
            }
            try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        } catch {
            print("UI test storage reset failed: \(error.localizedDescription)")
        }
        return directory.appendingPathComponent("store.json")
    }
}
