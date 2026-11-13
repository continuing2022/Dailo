import Foundation

struct AppSettings: Codable, Sendable, Equatable {
    static let allowedSnoozeMinutes = [10, 15, 30]
    var soundEnabled = true
    var badgeEnabled = false
    var dailySummaryEnabled = false
    var snoozeMinutes = 10

    func validated() throws -> AppSettings {
        guard Self.allowedSnoozeMinutes.contains(snoozeMinutes) else {
            throw SettingsError.invalidSnooze
        }
        return self
    }
}

enum SettingsError: LocalizedError {
    case invalidSnooze
    var errorDescription: String? { "稍后提醒只支持 10、15 或 30 分钟" }
}
