import Foundation

enum DailoDateFormatting {
    static func header(for date: Date, calendar: Calendar = .current) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.calendar = calendar
        formatter.dateFormat = "M月d日"
        let weekday = Weekday(calendarValue: calendar.component(.weekday, from: date))?.shortChineseName ?? ""
        return formatter.string(from: date) + " 周" + weekday
    }

    static func remaining(until date: Date, from now: Date) -> String {
        let minutes = max(0, Int(date.timeIntervalSince(now) / 60))
        if minutes >= 60 { return "还有 \(minutes / 60) 小时" }
        return "还有 \(minutes) 分钟"
    }
}
