import Foundation

struct DailoStats: Codable, Sendable, Equatable {
    var bestStreak: Int
    var bestStreakDate: DateKey?

    init(bestStreak: Int = 0, bestStreakDate: DateKey? = nil) {
        self.bestStreak = bestStreak
        self.bestStreakDate = bestStreakDate
    }
}

struct DailoData: Codable, Sendable, Equatable {
    static let currentSchemaVersion = 1

    var schemaVersion: Int
    var version: Int
    var tasks: [ReminderTask]
    var checkIns: [CheckIn]
    var stats: DailoStats

    init(
        schemaVersion: Int = Self.currentSchemaVersion,
        version: Int = 1,
        tasks: [ReminderTask] = [],
        checkIns: [CheckIn] = [],
        stats: DailoStats = DailoStats()
    ) {
        self.schemaVersion = schemaVersion
        self.version = version
        self.tasks = tasks
        self.checkIns = checkIns
        self.stats = stats
    }

    static let empty = DailoData()

    private enum CodingKeys: String, CodingKey {
        case schemaVersion, version, tasks, checkIns, stats
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        schemaVersion = try container.decode(Int.self, forKey: .schemaVersion)
        version = try container.decode(Int.self, forKey: .version)
        tasks = try container.decode([ReminderTask].self, forKey: .tasks)
        checkIns = try container.decode([CheckIn].self, forKey: .checkIns)
        stats = try container.decodeIfPresent(DailoStats.self, forKey: .stats) ?? DailoStats()
    }
}

extension DailoData {
    func fillingMissingArchiveDates(today: DateKey) -> DailoData {
        var result = self
        for index in result.tasks.indices where result.tasks[index].isArchived && result.tasks[index].archivedOn == nil {
            result.tasks[index].archivedOn = today
        }
        return result
    }
}
