import AppIntents
import SwiftUI
import WidgetKit

struct DailoWidgetConfigurationIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "Dailo"
    static let description = IntentDescription("显示今天的事项")
}

struct DailoWidgetEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot
}

struct DailoTimelineProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> DailoWidgetEntry {
        DailoWidgetEntry(date: Date(), snapshot: .empty(at: Date()))
    }

    func snapshot(
        for configuration: DailoWidgetConfigurationIntent,
        in context: Context
    ) async -> DailoWidgetEntry {
        loadEntry(at: Date())
    }

    func timeline(
        for configuration: DailoWidgetConfigurationIntent,
        in context: Context
    ) async -> Timeline<DailoWidgetEntry> {
        let now = Date()
        let snapshot = loadSnapshot(at: now)
        let models = WidgetTimelineBuilder.build(snapshot: snapshot, now: now)
        let entries = models.map { DailoWidgetEntry(date: $0.date, snapshot: $0.snapshot) }
        return Timeline(entries: entries, policy: .atEnd)
    }

    private func loadEntry(at date: Date) -> DailoWidgetEntry {
        DailoWidgetEntry(date: date, snapshot: loadSnapshot(at: date))
    }

    private func loadSnapshot(at date: Date) -> WidgetSnapshot {
        do {
            return try WidgetStorage.decoder().decode(
                WidgetSnapshot.self,
                from: Data(contentsOf: WidgetStorage.snapshotURL())
            )
        } catch {
            return .empty(at: date)
        }
    }
}

struct DailoWidget: Widget {
    static let kind = "DailoTodayWidget"

    var body: some WidgetConfiguration {
        AppIntentConfiguration(
            kind: Self.kind,
            intent: DailoWidgetConfigurationIntent.self,
            provider: DailoTimelineProvider()
        ) { entry in
            DailoWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Dailo 今天")
        .description("查看并完成今天的事项")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

private struct DailoWidgetEntryView: View {
    @Environment(\.widgetFamily) private var family
    let entry: DailoWidgetEntry

    @ViewBuilder
    var body: some View {
        switch family {
        case .systemSmall:
            SmallWidgetView(snapshot: entry.snapshot)
        case .systemLarge:
            LargeWidgetView(snapshot: entry.snapshot)
        default:
            MediumWidgetView(snapshot: entry.snapshot)
        }
    }
}
