import SwiftUI

enum AppTab: Int, CaseIterable {
    case today
    case tasks
    case stats
    case settings

    var title: String {
        switch self {
        case .today: "今天"
        case .tasks: "事项"
        case .stats: "统计"
        case .settings: "设置"
        }
    }

    var symbol: String {
        switch self {
        case .today: "house"
        case .tasks: "checklist"
        case .stats: "chart.bar"
        case .settings: "slider.horizontal.3"
        }
    }
}

struct RootView: View {
    @EnvironmentObject private var store: Store
    @State private var selectedTab = AppTab.today
    @State private var editorRoute: TaskEditorRoute?
    @State private var didHandleLaunchArgument = false
    let initialEditorArgument: String?
    let initialTab: AppTab
    let widgetPreview: WidgetPreviewSize?

    init(
        initialEditorArgument: String? = nil,
        initialTab: AppTab = .today,
        widgetPreview: WidgetPreviewSize? = nil
    ) {
        self.initialEditorArgument = initialEditorArgument
        self.initialTab = initialTab
        self.widgetPreview = widgetPreview
        _selectedTab = State(initialValue: initialTab)
    }

    var body: some View {
        Group {
            if let widgetPreview {
                WidgetPreviewView(size: widgetPreview)
            } else {
                mainContent
            }
        }
        .onOpenURL(perform: handleURL)
    }

    private var mainContent: some View {
        GeometryReader { proxy in
            ZStack(alignment: .bottom) {
                DailoBackground()
                Group {
                    switch selectedTab {
                    case .today:
                        TodayView(
                            onAdd: { editorRoute = .new },
                            onEdit: { editorRoute = .edit($0) }
                        )
                    case .tasks:
                        TasksView(
                            onAdd: { editorRoute = .new },
                            onEdit: { editorRoute = .edit($0) }
                        )
                    case .stats:
                        StatsView()
                    case .settings:
                        PlaceholderView(title: AppTab.settings.title)
                    }
                }
                .id(selectedTab)
                .transition(.opacity)
                .animation(.easeInOut(duration: DailoMetrics.tabTransitionDuration), value: selectedTab)

                FloatingTabBar(selection: $selectedTab)
                    .padding(.horizontal, DailoMetrics.tabHorizontal)
                    .padding(.bottom, DailoMetrics.tabBottom)
                    .offset(y: proxy.safeAreaInsets.bottom)
                    .ignoresSafeArea(.container, edges: .bottom)
            }
        }
        .tint(.dailoInk)
        .sheet(item: $editorRoute) { route in
            TaskEditorView(task: task(for: route), now: store.now)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
                .presentationBackground(.clear)
        }
        .onAppear(perform: handleLaunchArgument)
    }

    private func handleURL(_ url: URL) {
        guard url.scheme == "dailo", url.host == "today" else { return }
        selectedTab = .today
    }

    private func task(for route: TaskEditorRoute) -> ReminderTask? {
        guard case let .edit(id) = route else { return nil }
        return store.data.tasks.first { $0.id == id }
    }

    private func handleLaunchArgument() {
        guard !didHandleLaunchArgument else { return }
        didHandleLaunchArgument = true
        switch initialEditorArgument {
        case "new":
            editorRoute = .new
        case "edit":
            if let task = store.data.tasks.first(where: { $0.title == "健身" }) {
                editorRoute = .edit(task.id)
            }
        default:
            break
        }
    }
}

private enum TaskEditorRoute: Identifiable {
    case new
    case edit(UUID)

    var id: String {
        switch self {
        case .new: "new"
        case let .edit(id): "edit-\(id.uuidString)"
        }
    }
}
