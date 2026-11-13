import Foundation

struct WidgetNextItem: Codable, Sendable, Equatable {
    let time: String
    let title: String
}

struct WidgetItem: Identifiable, Codable, Sendable, Equatable {
    let slotID: UUID
    let taskID: UUID
    let time: String
    let title: String
    let iconName: String
    let colorName: String
    let scheduledAt: Date
    var isDone: Bool
    var isNext: Bool
    var isMissed: Bool

    var id: UUID { slotID }
}

struct WidgetSnapshot: Codable, Sendable, Equatable {
    static let maximumVisibleItems = 5

    let generatedAt: Date
    let dateKey: DateKey
    let todayTotal: Int
    let todayCompleted: Int
    let remaining: Int
    let streak: Int
    let nextItem: WidgetNextItem?
    let items: [WidgetItem]
    let timelineItems: [WidgetItem]

    init(
        generatedAt: Date,
        dateKey: DateKey,
        todayTotal: Int,
        todayCompleted: Int,
        remaining: Int,
        streak: Int,
        nextItem: WidgetNextItem?,
        items: [WidgetItem],
        timelineItems: [WidgetItem] = []
    ) {
        self.generatedAt = generatedAt
        self.dateKey = dateKey
        self.todayTotal = todayTotal
        self.todayCompleted = todayCompleted
        self.remaining = remaining
        self.streak = streak
        self.nextItem = nextItem
        self.items = Array(items.sorted { $0.scheduledAt < $1.scheduledAt }
            .prefix(Self.maximumVisibleItems))
        self.timelineItems = timelineItems.sorted { $0.scheduledAt < $1.scheduledAt }
    }

    static func empty(at date: Date, calendar: Calendar = .current) -> WidgetSnapshot {
        WidgetSnapshot(
            generatedAt: date,
            dateKey: DateKey(containing: date, calendar: calendar),
            todayTotal: 0,
            todayCompleted: 0,
            remaining: 0,
            streak: 0,
            nextItem: nil,
            items: []
        )
    }
}

struct WidgetModel: Sendable, Equatable {
    let dateText: String
    let completedText: String
    let remainingText: String
    let streakText: String
    let nextText: String?
    let items: [WidgetItem]

    init(snapshot: WidgetSnapshot, calendar: Calendar = .current) {
        dateText = Self.dateText(for: snapshot.dateKey, calendar: calendar)
        completedText = "\(snapshot.todayCompleted) / \(snapshot.todayTotal)"
        remainingText = "还剩 \(snapshot.remaining) 件"
        streakText = "连续 \(snapshot.streak) 天"
        nextText = snapshot.nextItem.map { "下一件 \($0.time) \($0.title)" }
        items = snapshot.items
    }

    var isEmpty: Bool { items.isEmpty }

    private static func dateText(for key: DateKey, calendar: Calendar) -> String {
        let weekday = key.weekday(calendar: calendar)?.shortChineseName ?? ""
        return "\(key.month)月\(key.day)日 周\(weekday)"
    }
}
