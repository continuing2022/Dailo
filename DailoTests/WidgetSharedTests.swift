import XCTest
@testable import Dailo

final class WidgetSharedTests: XCTestCase {
    func testTimelineUsesFortyEightHourWindowInOrderAndProjectsState() throws {
        let calendar = Calendar(identifier: .gregorian)
        let now = try XCTUnwrap(calendar.date(from: DateComponents(
            year: 2026,
            month: 11,
            day: 13,
            hour: 10
        )))
        let taskID = UUID()
        let first = item(taskID: taskID, at: now.addingTimeInterval(5 * 60), done: true)
        let second = item(taskID: UUID(), at: now.addingTimeInterval(10 * 60), done: false)
        let third = item(taskID: UUID(), at: now.addingTimeInterval(20 * 60), done: false)
        let outside = item(taskID: UUID(), at: now.addingTimeInterval(49 * 60 * 60), done: false)
        let snapshot = WidgetSnapshot(
            generatedAt: now,
            dateKey: DateKey(containing: now, calendar: calendar),
            todayTotal: 4,
            todayCompleted: 1,
            remaining: 3,
            streak: 2,
            nextItem: nil,
            items: [first, second, third, outside],
            timelineItems: [outside, third, first, second]
        )

        let entries = WidgetTimelineBuilder.build(snapshot: snapshot, now: now, calendar: calendar)

        XCTAssertEqual(entries.count, 4)
        XCTAssertEqual(entries.map(\.date), entries.map(\.date).sorted())
        XCTAssertLessThanOrEqual(
            try XCTUnwrap(entries.last).date,
            now.addingTimeInterval(DailoMetrics.widgetTimelineDuration)
        )
        XCTAssertTrue(try XCTUnwrap(entries.first?.snapshot.items.first(where: { $0.slotID == first.slotID })).isDone)
        XCTAssertTrue(try XCTUnwrap(entries[2].snapshot.items.first(where: { $0.slotID == second.slotID })).isNext)
        XCTAssertTrue(try XCTUnwrap(entries[3].snapshot.items.first(where: { $0.slotID == third.slotID })).isNext)
        XCTAssertTrue(try XCTUnwrap(entries[3].snapshot.items.first(where: { $0.slotID == second.slotID })).isMissed)
    }

    func testEmptySnapshotProducesEmptyModelsForAllSizes() {
        let snapshot = WidgetSnapshot.empty(at: Date(timeIntervalSince1970: 1_794_541_200))
        let models = (0..<3).map { _ in WidgetModel(snapshot: snapshot) }
        XCTAssertTrue(models.allSatisfy(\.isEmpty))
        XCTAssertTrue(models.allSatisfy { $0.nextText == nil })
    }

    @MainActor
    func testWidgetActionWritesOnceRejectsInvalidSlotAndUsesWidgetSource() throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let storeURL = directory.appendingPathComponent("store.json")
        let snapshotURL = directory.appendingPathComponent("snapshot.json")
        let now = Date(timeIntervalSince1970: 1_794_541_200)
        let slot = TimeSlot(hour: 15, minute: 30)
        let task = ReminderTask(
            title: "喝水",
            iconName: "drop",
            colorName: .sky,
            sortIndex: 0,
            repeat: .daily,
            slots: [slot],
            createdAt: now.addingTimeInterval(-86_400)
        )
        try WidgetStorage.encoder().encode(DailoData(tasks: [task]))
            .write(to: storeURL, options: .atomic)

        XCTAssertTrue(WidgetActionService.checkIn(
            taskID: task.id,
            slotID: slot.id,
            now: now,
            storeURL: storeURL,
            snapshotURL: snapshotURL
        ))
        XCTAssertFalse(WidgetActionService.checkIn(
            taskID: task.id,
            slotID: slot.id,
            now: now,
            storeURL: storeURL,
            snapshotURL: snapshotURL
        ))
        XCTAssertFalse(WidgetActionService.checkIn(
            taskID: task.id,
            slotID: UUID(),
            now: now,
            storeURL: storeURL,
            snapshotURL: snapshotURL
        ))
        let saved = try WidgetStorage.decoder().decode(
            DailoData.self,
            from: Data(contentsOf: storeURL)
        )
        XCTAssertEqual(saved.checkIns.count, 1)
        XCTAssertEqual(saved.checkIns.first?.source, .widget)
        XCTAssertTrue(FileManager.default.fileExists(atPath: snapshotURL.path))
    }

    func testSnapshotRoundTrip() throws {
        let now = Date(timeIntervalSince1970: 1_794_541_200)
        let snapshot = WidgetSnapshot(
            generatedAt: now,
            dateKey: DateKey(containing: now),
            todayTotal: 1,
            todayCompleted: 0,
            remaining: 1,
            streak: 12,
            nextItem: WidgetNextItem(time: "15:30", title: "喝水"),
            items: [item(taskID: UUID(), at: now, done: false)]
        )
        let encoded = try WidgetStorage.encoder().encode(snapshot)
        let decoded = try WidgetStorage.decoder().decode(WidgetSnapshot.self, from: encoded)
        XCTAssertEqual(decoded, snapshot)
    }

    func testSnapshotLimitsItemsToFiveAndSortsByTime() {
        let now = Date(timeIntervalSince1970: 1_794_541_200)
        let items = (0..<6).reversed().map {
            item(taskID: UUID(), at: now.addingTimeInterval(Double($0 * 60)), done: false)
        }
        let snapshot = WidgetSnapshot(
            generatedAt: now,
            dateKey: DateKey(containing: now),
            todayTotal: 6,
            todayCompleted: 0,
            remaining: 6,
            streak: 0,
            nextItem: nil,
            items: items
        )
        XCTAssertEqual(snapshot.items.count, WidgetSnapshot.maximumVisibleItems)
        XCTAssertEqual(snapshot.items.map(\.scheduledAt), snapshot.items.map(\.scheduledAt).sorted())
    }

    private func item(taskID: UUID, at date: Date, done: Bool) -> WidgetItem {
        WidgetItem(
            slotID: UUID(),
            taskID: taskID,
            time: "10:00",
            title: "事项",
            iconName: "bell",
            colorName: "mint",
            scheduledAt: date,
            isDone: done,
            isNext: false,
            isMissed: false
        )
    }
}
