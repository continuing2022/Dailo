import XCTest
@testable import Dailo

@MainActor
final class StoreTests: XCTestCase {
    func testSaveThenLoadRoundTrip() throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("store.json")
        let now = try TestFixtures.date(2026, 11, 13, 14, 20)
        let writer = Store(storageURL: url, nowProvider: FixedNowProvider(now: now))
        let task = try TestFixtures.task(title: "往返")
        writer.replaceData(DailoData(tasks: [task]))
        try writer.save()

        let reader = Store(storageURL: url, nowProvider: FixedNowProvider(now: now))
        XCTAssertEqual(reader.data, writer.data)
        XCTAssertTrue(reader.issues.isEmpty)
    }

    func testCorruptFileIsBackedUpAndStartsEmpty() throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("store.json")
        try Data("not-json".utf8).write(to: url)
        let now = try TestFixtures.date(2026, 11, 13, 14, 20)

        let store = Store(storageURL: url, nowProvider: FixedNowProvider(now: now))
        let names = try FileManager.default.contentsOfDirectory(atPath: directory.path)
        XCTAssertEqual(store.data, .empty)
        XCTAssertFalse(store.issues.isEmpty)
        XCTAssertTrue(names.contains { $0.hasPrefix("store.corrupt-") && $0.hasSuffix(".json") })
        XCTAssertFalse(FileManager.default.fileExists(atPath: url.path))
    }

    func testDemoDataSeedingIsIdempotent() throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("store.json")
        let now = DemoData.now(calendar: TestFixtures.calendar)

        let first = Store(storageURL: url, nowProvider: FixedNowProvider(now: now), demoMode: true)
        let seeded = first.data
        let second = Store(storageURL: url, nowProvider: FixedNowProvider(now: now), demoMode: true)

        XCTAssertEqual(seeded.tasks.count, 6)
        XCTAssertEqual(second.data, seeded)
        XCTAssertTrue(second.issues.isEmpty)
    }

    func testExternalVersionChangeReloadsWhenModificationDateIsUnchanged() throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("store.json")
        let now = try TestFixtures.date(2026, 11, 13, 14, 20)
        let store = Store(storageURL: url, nowProvider: FixedNowProvider(now: now))
        try store.save()
        let originalDate = try XCTUnwrap(
            try FileManager.default.attributesOfItem(atPath: url.path)[.modificationDate] as? Date
        )
        let external = DailoData(version: store.data.version + 1, tasks: [try TestFixtures.task()])
        try WidgetStorage.encoder().encode(external).write(to: url, options: .atomic)
        try FileManager.default.setAttributes([.modificationDate: originalDate], ofItemAtPath: url.path)

        XCTAssertTrue(store.reloadIfChangedExternally())
        XCTAssertEqual(store.data.version, external.version)
        XCTAssertEqual(store.data.tasks, external.tasks)
    }

    func testSchemaMismatchRecoversAsCorruption() throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("store.json")
        let now = try TestFixtures.date(2026, 11, 13, 14, 20)
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let incompatible = DailoData(schemaVersion: 99)
        try encoder.encode(incompatible).write(to: url)

        let store = Store(storageURL: url, nowProvider: FixedNowProvider(now: now))
        XCTAssertEqual(store.data, .empty)
        XCTAssertEqual(store.issues.count, 1)
    }

    func testLegacyJSONWithoutStatsDecodesWithDefaults() throws {
        let task = try TestFixtures.task()
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let encoded = try encoder.encode(DailoData(tasks: [task]))
        var object = try XCTUnwrap(JSONSerialization.jsonObject(with: encoded) as? [String: Any])
        object.removeValue(forKey: "stats")
        let legacy = try JSONSerialization.data(withJSONObject: object)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601

        let decoded = try decoder.decode(DailoData.self, from: legacy)

        XCTAssertEqual(decoded.stats, DailoStats())
    }

    func testBestStreakPersistsAfterLaterBreak() throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("store.json")
        let task = try TestFixtures.task()
        let slot = try XCTUnwrap(task.slots.first)
        let first = DateKey(year: 2026, month: 11, day: 1)
        let records = try (0..<3).map {
            try TestFixtures.checkIn(
                task: task,
                slot: slot,
                date: first.advanced(by: $0, calendar: TestFixtures.calendar)
            )
        }
        let completedNow = try TestFixtures.date(2026, 11, 3, 12)
        let writer = Store(storageURL: url, nowProvider: FixedNowProvider(now: completedNow))
        writer.replaceData(DailoData(tasks: [task], checkIns: records))
        try writer.save()
        XCTAssertEqual(writer.data.stats.bestStreak, 3)

        let brokenNow = try TestFixtures.date(2026, 11, 5, 12)
        let afterBreak = Store(storageURL: url, nowProvider: FixedNowProvider(now: brokenNow))
        try afterBreak.save()
        let reloaded = Store(storageURL: url, nowProvider: FixedNowProvider(now: brokenNow))

        XCTAssertEqual(reloaded.data.stats.bestStreak, 3)
        XCTAssertEqual(reloaded.data.stats.bestStreakDate, DateKey(year: 2026, month: 11, day: 3))
    }

    private func temporaryDirectory() throws -> URL {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("DailoTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory
    }
}
