import Foundation

struct DailoData: Codable, Sendable, Equatable {
    static let currentSchemaVersion = 1

    var schemaVersion: Int
    var version: Int
    var tasks: [ReminderTask]
    var checkIns: [CheckIn]

    init(
        schemaVersion: Int = Self.currentSchemaVersion,
        version: Int = 1,
        tasks: [ReminderTask] = [],
        checkIns: [CheckIn] = []
    ) {
        self.schemaVersion = schemaVersion
        self.version = version
        self.tasks = tasks
        self.checkIns = checkIns
    }

    static let empty = DailoData()
}
