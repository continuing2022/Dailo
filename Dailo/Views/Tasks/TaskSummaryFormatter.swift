import Foundation

enum TaskSummaryFormatter {
    static func summary(for task: ReminderTask) -> String {
        let times = task.slots.sorted().map(\.formattedTime).joined(separator: "、")
        switch task.repeat {
        case let .once(date):
            return "仅一次 · \(date.month)月\(date.day)日 · \(times)"
        case .daily, .weekdays, .custom:
            return "\(task.repeat.displayName) · \(times)"
        }
    }
}
