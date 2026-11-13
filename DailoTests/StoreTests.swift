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

        XCTAssertEqual(seeded.tasks.count, 5)
        XCTAssertEqual(second.data, seeded)
        XCTAssertTrue(second.issues.isEmpty)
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

    private func temporaryDirectory() throws -> URL {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("DailoTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory
    }
}
