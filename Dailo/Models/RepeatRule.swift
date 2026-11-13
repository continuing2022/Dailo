import Foundation

enum RepeatRule: Codable, Sendable, Equatable {
    case daily
    case weekdays
    case custom(Set<Weekday>)
    case once(DateKey)

    func occurs(on dateKey: DateKey, calendar: Calendar = .current) -> Bool {
        switch self {
        case .daily:
            true
        case .weekdays:
            dateKey.weekday(calendar: calendar).map { ![Weekday.saturday, .sunday].contains($0) } ?? false
        case let .custom(days):
            dateKey.weekday(calendar: calendar).map(days.contains) ?? false
        case let .once(date):
            date == dateKey
        }
    }

    var displayName: String {
        switch self {
        case .daily:
            "每天"
        case .weekdays:
            "工作日"
        case let .custom(days):
            Weekday.ordered.filter(days.contains).map(\.shortChineseName).joined(separator: "、").withPrefix("周")
        case .once:
            "仅一次"
        }
    }
}

private extension String {
    func withPrefix(_ prefix: String) -> String { isEmpty ? self : prefix + self }
}
