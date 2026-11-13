import Foundation

struct DateKey: Hashable, Sendable, Comparable {
    let year: Int
    let month: Int
    let day: Int

    init(year: Int, month: Int, day: Int) {
        self.year = year
        self.month = month
        self.day = day
    }

    init?(stringValue: String) {
        let pieces = stringValue.split(separator: "-")
        guard pieces.count == 3,
              let year = Int(pieces[0]),
              let month = Int(pieces[1]),
              let day = Int(pieces[2]),
              (1...12).contains(month),
              (1...31).contains(day) else { return nil }
        self.init(year: year, month: month, day: day)
    }

    init(containing date: Date, calendar: Calendar = .current) {
        let shifted = calendar.date(byAdding: .hour, value: -Self.dayBoundaryHour, to: date) ?? date
        let components = calendar.dateComponents([.year, .month, .day], from: shifted)
        year = components.year ?? 1
        month = components.month ?? 1
        day = components.day ?? 1
    }

    func advanced(by days: Int, calendar: Calendar = .current) -> DateKey {
        guard let base = calendar.date(from: dateComponents(hour: Self.safeHour)),
              let advanced = calendar.date(byAdding: .day, value: days, to: base) else {
            return self
        }
        return DateKey(containing: calendar.date(byAdding: .hour, value: Self.dayBoundaryHour, to: advanced) ?? advanced, calendar: calendar)
    }

    func dateComponents(hour: Int = Self.dayBoundaryHour, minute: Int = 0) -> DateComponents {
        DateComponents(year: year, month: month, day: day, hour: hour, minute: minute)
    }

    func date(atHour hour: Int, minute: Int, calendar: Calendar = .current) -> Date? {
        let baseDay = hour < Self.dayBoundaryHour ? advanced(by: 1, calendar: calendar) : self
        return calendar.date(from: baseDay.dateComponents(hour: hour, minute: minute))
    }

    func weekday(calendar: Calendar = .current) -> Weekday? {
        guard let date = calendar.date(from: dateComponents(hour: Self.safeHour)) else { return nil }
        return Weekday(calendarValue: calendar.component(.weekday, from: date))
    }

    func isBefore(_ other: DateKey) -> Bool { self < other }
    func isAfter(_ other: DateKey) -> Bool { self > other }

    var stringValue: String { String(format: "%04d-%02d-%02d", year, month, day) }

    static func < (lhs: DateKey, rhs: DateKey) -> Bool {
        (lhs.year, lhs.month, lhs.day) < (rhs.year, rhs.month, rhs.day)
    }

    private static let dayBoundaryHour = 4
    private static let safeHour = 12
}

extension DateKey: Codable {
    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let value = try container.decode(String.self)
        guard let dateKey = DateKey(stringValue: value) else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Invalid DateKey: \(value)")
        }
        self = dateKey
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(stringValue)
    }
}
