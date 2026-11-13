import SwiftUI

@main
struct DailoApp: App {
    @StateObject private var store: Store
    private let initialEditorArgument: String?

    init() {
        let options = AppLaunchOptions(arguments: ProcessInfo.processInfo.arguments)
        let isDemo = options.isDemo
        let provider: any NowProvider = isDemo
            ? FixedNowProvider(
                now: DemoData.now(hour: options.demoHour, minute: options.demoMinute)
            )
            : SystemNowProvider()
        _store = StateObject(wrappedValue: Store(nowProvider: provider, demoMode: isDemo))
        initialEditorArgument = options.editorArgument
    }

    var body: some Scene {
        WindowGroup {
            RootView(initialEditorArgument: initialEditorArgument)
                .environmentObject(store)
                .preferredColorScheme(.light)
        }
    }
}

private struct AppLaunchOptions {
    let isDemo: Bool
    let editorArgument: String?
    let demoHour: Int
    let demoMinute: Int

    init(arguments: [String]) {
        isDemo = arguments.contains("--demo-data")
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
