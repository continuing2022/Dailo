import XCTest
@testable import Dailo

@MainActor
final class StoreInteractionTests: XCTestCase {
    func testCheckInIsIdempotentAndCanBeCancelled() throws {
        let context = try makeStore()
        defer { try? FileManager.default.removeItem(at: context.directory) }
        let task = try TestFixtures.task()
        let slot = try XCTUnwrap(task.slots.first)
        context.store.replaceData(DailoData(tasks: [task]))
        let dateKey = DateKey(containing: context.now, calendar: TestFixtures.calendar)

        XCTAssertTrue(
            try context.store.checkIn(
                taskID: task.id,
                slotID: slot.id,
                dateKey: dateKey,
                completedAt: context.now
            )
        )
        XCTAssertFalse(
            try context.store.checkIn(
                taskID: task.id,
                slotID: slot.id,
                dateKey: dateKey,
                completedAt: context.now
            )
        )
        XCTAssertEqual(context.store.data.checkIns.count, 1)

        XCTAssertTrue(try context.store.cancelCheckIn(taskID: task.id, slotID: slot.id, dateKey: dateKey))
        XCTAssertTrue(context.store.data.checkIns.isEmpty)
    }

    func testWholeDayCheckInMatchesEverySlotForTaskAndDate() throws {
        let task = try TestFixtures.task(slots: [TimeSlot(hour: 9, minute: 0), TimeSlot(hour: 18, minute: 0)])
        let dateKey = DateKey(year: 2026, month: 11, day: 13)
        let record = CheckIn(
            taskID: task.id,
            slotID: nil,
            dateKey: dateKey,
            completedAt: try TestFixtures.date(2026, 11, 13, 18),
            source: .widget
        )

        XCTAssertTrue(record.matches(taskID: task.id, slotID: task.slots[0].id, dateKey: dateKey))
        XCTAssertTrue(record.matches(taskID: task.id, slotID: task.slots[1].id, dateKey: dateKey))
        XCTAssertFalse(record.matches(taskID: UUID(), slotID: task.slots[0].id, dateKey: dateKey))
    }

    func testDeletingTaskCascadesItsCheckIns() throws {
        let context = try makeStore()
        defer { try? FileManager.default.removeItem(at: context.directory) }
        let task = try TestFixtures.task()
        let other = try TestFixtures.task(title: "保留")
        let slot = try XCTUnwrap(task.slots.first)
        let dateKey = DateKey(containing: context.now, calendar: TestFixtures.calendar)
        let record = CheckIn(
            taskID: task.id,
            slotID: slot.id,
            dateKey: dateKey,
            completedAt: context.now,
            source: .app
        )
        context.store.replaceData(DailoData(tasks: [task, other], checkIns: [record]))

        try context.store.deleteTask(id: task.id)

        XCTAssertEqual(context.store.data.tasks.map(\.id), [other.id])
        XCTAssertTrue(context.store.data.checkIns.isEmpty)
    }

    func testNextOccurrenceAdvancesAfterCheckIn() throws {
        let context = try makeStore(hour: 8)
        defer { try? FileManager.default.removeItem(at: context.directory) }
        let first = TimeSlot(hour: 9, minute: 0)
        let second = TimeSlot(hour: 10, minute: 0)
        let task = try TestFixtures.task(slots: [first, second])
        context.store.replaceData(DailoData(tasks: [task]))
        let before = TodayPresentationBuilder.build(
            data: context.store.data,
            now: context.now,
            calendar: TestFixtures.calendar
        )
        XCTAssertEqual(before.next?.slot.id, first.id)

        try context.store.checkIn(
            taskID: task.id,
            slotID: first.id,
            dateKey: before.dateKey,
            completedAt: context.now
        )
        let after = TodayPresentationBuilder.build(
            data: context.store.data,
            now: context.now,
            calendar: TestFixtures.calendar
        )

        XCTAssertEqual(after.next?.slot.id, second.id)
        XCTAssertEqual(after.completedCount, 1)
    }

    func testSkipRemovesTaskFromPendingAndCancelRestoresIt() throws {
        let context = try makeStore(hour: 8)
        defer { try? FileManager.default.removeItem(at: context.directory) }
        var task = try TestFixtures.task(slots: [TimeSlot(hour: 9, minute: 0)])
        context.store.replaceData(DailoData(tasks: [task]))
        let dateKey = DateKey(containing: context.now, calendar: TestFixtures.calendar)
        task.skips.insert(dateKey)

        try context.store.upsertTask(task)
        let skipped = TodayPresentationBuilder.build(
            data: context.store.data,
            now: context.now,
            calendar: TestFixtures.calendar
        )

        XCTAssertTrue(skipped.rows.allSatisfy { $0.state == .skipped })
        XCTAssertNil(skipped.next)
        XCTAssertEqual(skipped.totalCount, 0)
        XCTAssertTrue(skipped.allSkipped)
        XCTAssertEqual(skipped.sections.first?.countedRows.count, 0)

        task.skips.remove(dateKey)
        try context.store.upsertTask(task)
        let restored = TodayPresentationBuilder.build(
            data: context.store.data,
            now: context.now,
            calendar: TestFixtures.calendar
        )
        XCTAssertEqual(restored.next?.task.id, task.id)
        XCTAssertEqual(restored.totalCount, 1)
    }

    private func makeStore(hour: Int = 14) throws -> (store: Store, directory: URL, now: Date) {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("DailoInteractionTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let now = try TestFixtures.date(2026, 11, 13, hour, 20)
        let store = Store(
            storageURL: directory.appendingPathComponent("store.json"),
            nowProvider: FixedNowProvider(now: now)
        )
        return (store, directory, now)
    }
}
