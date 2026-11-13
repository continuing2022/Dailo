import Combine
import Synchronization
import XCTest
@testable import Dailo

@MainActor
final class StoreReliabilityTests: XCTestCase {
    func testUnwritableStorageRollsBackEveryMutationAndStats() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("store.json")
        let now = try TestFixtures.date(2026, 11, 13)
        let store = Store(storageURL: url, nowProvider: FixedNowProvider(now: now))
        let task = try TestFixtures.task(slots: [TimeSlot(hour: 9, minute: 0), TimeSlot(hour: 18, minute: 0)])
        let record = try TestFixtures.checkIn(task: task, slot: task.slots[0], date: DateKey(containing: now))
        store.replaceData(DailoData(tasks: [task], checkIns: [record]))
        try store.save()
        let original = store.data
        try FileManager.default.removeItem(at: url)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        var hookCount = 0
        store.configureNotificationHooks(onMutation: { hookCount += 1 }, onFirstTaskSaved: {})
        var archived = task
        archived.isArchived = true
        let operations: [() throws -> Void] = [
            { try store.deleteTask(id: task.id) },
            { try store.upsertTask(archived) },
            { _ = try store.checkIn(taskID: task.id, slotID: task.slots[1].id,
                                  dateKey: record.dateKey, completedAt: now) },
            { _ = try store.cancelCheckIn(taskID: task.id, slotID: task.slots[0].id, dateKey: record.dateKey) },
            { try store.importData(.empty) }
        ]
        for operation in operations {
            XCTAssertThrowsError(try operation())
            XCTAssertEqual(store.data, original)
        }
        XCTAssertEqual(hookCount, 0)
    }

    func testSaveOnlyPersistsWithoutRecordingStats() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let url = directory.appendingPathComponent("store.json")
        let task = try TestFixtures.task()
        let now = try TestFixtures.date(2026, 11, 13)
        let record = try TestFixtures.checkIn(task: task, slot: task.slots[0], date: DateKey(containing: now))
        let original = DailoData(tasks: [task], checkIns: [record])
        try DataBackup.encode(original).write(to: url)
        let store = Store(storageURL: url, nowProvider: FixedNowProvider(now: now))
        try store.save()
        XCTAssertEqual(store.data, original)
        XCTAssertEqual(try DataBackup.decode(Data(contentsOf: url)), original)
        store.recordStats()
        XCTAssertEqual(store.data.stats.bestStreak, 1)
    }

    func testClockTickPublishesAndMovesAcrossFourAMDateKey() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let calendar = Calendar.current
        let before = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 11, day: 13, hour: 3, minute: 59)))
        let after = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 11, day: 13, hour: 4)))
        let clock = ControlledClock(now: before)
        let store = Store(storageURL: directory.appendingPathComponent("store.json"), nowProvider: clock)
        var emissions = 0
        var reschedules = 0
        let observation = store.$clockRevision.dropFirst().sink { _ in emissions += 1 }
        store.configureNotificationHooks(onMutation: { reschedules += 1 }, onFirstTaskSaved: {})
        XCTAssertEqual(DateKey(containing: store.now), DateKey(year: 2026, month: 11, day: 12))
        clock.set(after)
        store.clockTick()
        XCTAssertEqual(DateKey(containing: store.now), DateKey(year: 2026, month: 11, day: 13))
        XCTAssertEqual(emissions, 1)
        XCTAssertEqual(reschedules, 1)
        withExtendedLifetime(observation) {}
    }

    func testArchiveDatePreservesHistoricalBreakAndBestStreak() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let today = DateKey(year: 2026, month: 11, day: 13)
        var archived = try TestFixtures.task(title: "将归档")
        let ongoing = try TestFixtures.task(title: "进行中")
        let days = (-4 ... -1).map { today.advanced(by: $0, calendar: TestFixtures.calendar) }
        let records = try days.flatMap { day in
            try [ongoing, archived].compactMap { task -> CheckIn? in
                if task.id == archived.id && day == days[1] { return nil }
                return try TestFixtures.checkIn(task: task, slot: task.slots[0], date: day)
            }
        }
        let store = Store(storageURL: directory.appendingPathComponent("store.json"),
                          nowProvider: FixedNowProvider(now: try TestFixtures.date(2026, 11, 13)))
        store.replaceData(DailoData(tasks: [ongoing, archived], checkIns: records))
        archived.isArchived = true
        try store.upsertTask(archived)
        XCTAssertEqual(store.data.tasks.first { $0.id == archived.id }?.archivedOn, today)
        let summary = StreakCalculator.globalSummary(tasks: store.data.tasks, checkIns: records,
                                                     through: days[3], calendar: TestFixtures.calendar)
        XCTAssertEqual(summary.current, 2)
        XCTAssertEqual(summary.best, 2)
        XCTAssertEqual(store.data.stats.bestStreak, 2)
        let heatmap = StatsCalculator.heatmap(data: store.data, today: today, calendar: TestFixtures.calendar)
        XCTAssertEqual(heatmap.first { $0.dateKey == days[1] }?.ratio, 0.5)
    }
}

private final class ControlledClock: NowProvider {
    private let value: Mutex<Date>
    init(now: Date) { value = Mutex(now) }
    var now: Date { value.withLock { $0 } }
    func set(_ date: Date) { value.withLock { $0 = date } }
}
