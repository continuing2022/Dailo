import XCTest
@testable import Dailo

@MainActor
final class TaskEditorStateTests: XCTestCase {
    func testValidationRejectsBlankNameAndEmptyTimeList() throws {
        let now = try TestFixtures.date(2026, 11, 13, 14, 20)
        var state = TaskEditorState(now: now, calendar: TestFixtures.calendar)
        state.title = "   \n"
        XCTAssertFalse(state.isValid)

        state.title = "喝水"
        state.slots = []
        XCTAssertFalse(state.isValid)
    }

    func testChangingRepeatRulePreservesSlots() throws {
        let now = try TestFixtures.date(2026, 11, 13, 14, 20)
        var state = TaskEditorState(now: now, calendar: TestFixtures.calendar)
        state.title = "喝水"
        state.slots = [TimeSlot(hour: 9, minute: 0), TimeSlot(hour: 15, minute: 30)]
        let originalSlots = state.slots

        state.setRepeatKind(.custom)
        state.setRepeatKind(.once)
        state.setRepeatKind(.weekdays)

        XCTAssertEqual(state.slots, originalSlots)
    }

    func testSavingProducesNormalizedModelAndPersistsIt() throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("store.json")
        let now = try TestFixtures.date(2026, 11, 13, 14, 20)
        let store = Store(storageURL: url, nowProvider: FixedNowProvider(now: now))
        var state = TaskEditorState(now: now, calendar: TestFixtures.calendar)
        state.title = "  健身  "
        state.iconName = "dumbbell"
        state.color = .lilac
        state.repeatKind = .custom
        state.customDays = [.monday, .wednesday, .friday]
        state.slots = [
            TimeSlot(hour: 20, minute: 0),
            TimeSlot(hour: 8, minute: 30),
            TimeSlot(hour: 20, minute: 0)
        ]

        let task = try XCTUnwrap(state.makeTask(existing: nil, sortIndex: 7, now: now))
        try store.upsertTask(task)
        let saved = try XCTUnwrap(store.data.tasks.first)

        XCTAssertEqual(saved.title, "健身")
        XCTAssertEqual(saved.sortIndex, 7)
        XCTAssertEqual(saved.repeat, .custom([.monday, .wednesday, .friday]))
        XCTAssertEqual(saved.slots.map(\.formattedTime), ["08:30", "20:00"])
        XCTAssertTrue(DailoTaskCatalog.iconNames.contains(saved.iconName))
        XCTAssertTrue(DailoTaskCatalog.colors.contains(saved.colorName))
    }

    private func temporaryDirectory() throws -> URL {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("DailoEditorTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory
    }
}
