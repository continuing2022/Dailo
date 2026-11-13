import Foundation

enum Weekday: Int, CaseIterable, Codable, Sendable, Equatable, Hashable {
    case monday = 2
    case tuesday = 3
    case wednesday = 4
    case thursday = 5
    case friday = 6
    case saturday = 7
    case sunday = 1

    init?(calendarValue: Int) {
        self.init(rawValue: calendarValue)
    }

    var calendarValue: Int { rawValue }

    var shortChineseName: String {
        switch self {
        case .monday: "一"
        case .tuesday: "二"
        case .wednesday: "三"
        case .thursday: "四"
        case .friday: "五"
        case .saturday: "六"
        case .sunday: "日"
        }
    }

    static let ordered: [Weekday] = [.monday, .tuesday, .wednesday, .thursday, .friday, .saturday, .sunday]
}
