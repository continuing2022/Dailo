import Foundation

struct TimeSlot: Identifiable, Codable, Sendable, Equatable, Hashable, Comparable {
    let id: UUID
    var title: String?
    var hour: Int
    var minute: Int
    var label: String?

    init(id: UUID = UUID(), title: String? = nil, hour: Int, minute: Int, label: String? = nil) {
        self.id = id
        self.title = title
        self.hour = hour
        self.minute = minute
        self.label = label
    }

    static func < (lhs: TimeSlot, rhs: TimeSlot) -> Bool {
        (lhs.hour, lhs.minute, lhs.id.uuidString) < (rhs.hour, rhs.minute, rhs.id.uuidString)
    }

    var formattedTime: String { String(format: "%02d:%02d", hour, minute) }
}
