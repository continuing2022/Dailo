import XCTest
@testable import Dailo

@MainActor
final class BackupSettingsTests: XCTestCase {
    func testExportImportRoundTripRestoresTasksCheckInsStatsAndSnapshot() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let now = DemoData.now()
        let store = Store(storageURL: directory.appendingPathComponent("store.json"), nowProvider: FixedNowProvider(now: now))
        try store.importData(DemoData.make())
        let original = store.data
        let json = try DataBackup.encode(original)
        XCTAssertTrue(String(decoding: json, as: UTF8.self).contains("schemaVersion"))
        try store.importData(.empty)
        XCTAssertTrue(store.data.tasks.isEmpty)
        try store.importData(DataBackup.decode(json))
        let reloaded = Store(storageURL: store.storageURL, nowProvider: FixedNowProvider(now: now))
        XCTAssertEqual(reloaded.data.tasks, original.tasks)
        XCTAssertEqual(reloaded.data.checkIns, original.checkIns)
        XCTAssertEqual(reloaded.data.stats, original.stats)
        let snapshot = try WidgetStorage.decoder().decode(WidgetSnapshot.self,
            from: Data(contentsOf: directory.appendingPathComponent("snapshot.json")))
        XCTAssertEqual(snapshot.todayTotal, 5)
        XCTAssertEqual(snapshot.todayCompleted, 2)
    }

    func testImportRejectsUnsupportedSchemaAndInvalidSlots() throws {
        XCTAssertThrowsError(try DataBackup.decode(DataBackup.encode(DailoData(schemaVersion: 99))))
        var invalid = DemoData.make()
        invalid.tasks[0].slots[0].hour = 24
        XCTAssertThrowsError(try DataBackup.decode(DataBackup.encode(invalid)))
        XCTAssertThrowsError(try DataBackup.decode(Data("broken".utf8)))
    }

    func testSettingsPersistIndependentlyAndRejectInvalidSnooze() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let url = directory.appendingPathComponent("settings.json")
        let store = SettingsStore(storageURL: url)
        var settings = AppSettings()
        settings.soundEnabled = false
        settings.badgeEnabled = true
        settings.dailySummaryEnabled = true
        settings.snoozeMinutes = 30
        try store.update(settings)
        XCTAssertEqual(SettingsStore(storageURL: url).settings, settings)
        var invalid = settings
        invalid.snoozeMinutes = 20
        XCTAssertThrowsError(try store.update(invalid))
        XCTAssertEqual(store.settings, settings)
        XCTAssertFalse(FileManager.default.fileExists(atPath: directory.appendingPathComponent("store.json").path))
    }

    func testDemoMatchesTodayAndWidgetFiveSlotsAndSectionCounts() {
        let data = DemoData.make(calendar: TestFixtures.calendar)
        let today = TodayPresentationBuilder.build(data: data, now: DemoData.now(calendar: TestFixtures.calendar), calendar: TestFixtures.calendar)
        XCTAssertEqual(data.tasks.count, 5)
        XCTAssertEqual(today.completedCount, 2)
        XCTAssertEqual(today.totalCount, 5)
        XCTAssertEqual(today.sections.map(\.handledCount), [2, 1, 0])
        XCTAssertEqual(today.sections.map { $0.countedRows.count }, [2, 2, 1])
        XCTAssertEqual(today.next?.task.title, "喝水")
        XCTAssertEqual(today.next?.slot.formattedTime, "15:30")
        let snapshot = WidgetSnapshotBuilder.build(data: data, now: DemoData.now(calendar: TestFixtures.calendar), calendar: TestFixtures.calendar)
        XCTAssertEqual(WidgetModel(snapshot: snapshot, calendar: TestFixtures.calendar).dateText, "11月13日 周五")
    }
}
