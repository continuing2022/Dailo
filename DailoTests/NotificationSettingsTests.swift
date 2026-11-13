import UserNotifications
import XCTest
@testable import Dailo

@MainActor
final class NotificationSettingsTests: XCTestCase {
    func testSoundSettingControlsRequestsAndForegroundPresentation() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let now = DemoData.now()
        let store = Store(storageURL: directory.appendingPathComponent("store.json"), nowProvider: FixedNowProvider(now: now))
        let settings = SettingsStore(storageURL: directory.appendingPathComponent("settings.json"))
        let scheduler = NotificationScheduler()
        let coordinator = NotificationCoordinator(store: store, settingsStore: settings, scheduler: scheduler, enabled: false)
        let plan = try XCTUnwrap(NotificationPlanner.plan(tasks: DemoData.make().tasks, checkIns: [], now: now).first)
        XCTAssertNotNil(scheduler.request(for: plan).content.sound)
        var muted = AppSettings()
        muted.soundEnabled = false
        try settings.update(muted)
        scheduler.configure(settings: settings.settings)
        XCTAssertNil(scheduler.request(for: plan).content.sound)
        XCTAssertFalse(coordinator.presentationOptions.contains(.sound))
        XCTAssertTrue(coordinator.presentationOptions.contains(.banner))
    }

    func testSnoozeSettingsChangeCategoryAndOnlyNewPlans() async throws {
        let scheduler = NotificationScheduler()
        let now = DemoData.now()
        let plan = try XCTUnwrap(NotificationPlanner.plan(tasks: DemoData.make().tasks, checkIns: [], now: now).first)
        let info = try XCTUnwrap(ReminderNotificationInfo(userInfo: plan.userInfo))
        let old = SnoozePlan.make(info: info, title: plan.title, subtitle: plan.subtitle, now: now)
        for minutes in AppSettings.allowedSnoozeMinutes {
            var settings = AppSettings()
            settings.snoozeMinutes = minutes
            scheduler.configure(settings: settings)
            let snooze = SnoozePlan.make(info: info, title: plan.title, subtitle: plan.subtitle, now: now, minutes: minutes)
            let request = scheduler.snoozeRequest(for: snooze, now: now)
            let trigger = try XCTUnwrap(request.trigger as? UNTimeIntervalNotificationTrigger)
            XCTAssertEqual(trigger.timeInterval, TimeInterval(minutes * 60))
            let categories = await UNUserNotificationCenter.current().notificationCategories()
            let category = try XCTUnwrap(categories.first { $0.identifier == NotificationBudget.categoryIdentifier })
            XCTAssertEqual(category.actions.last?.title, "稍后 \(minutes) 分钟")
        }
        XCTAssertEqual(old.fireDate.timeIntervalSince(now), 600)
        scheduler.configure(settings: AppSettings())
    }

    func testDoneActionCompletesOnlyCurrentSlot() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let now = DemoData.now()
        let store = Store(storageURL: directory.appendingPathComponent("store.json"), nowProvider: FixedNowProvider(now: now))
        let slots = [TimeSlot(hour: 9, minute: 0), TimeSlot(hour: 18, minute: 0)]
        let task = try TestFixtures.task(slots: slots)
        store.replaceData(DailoData(tasks: [task]))
        let info = try XCTUnwrap(ReminderNotificationInfo(userInfo: [
            "kind": NotificationBudget.reminderKind, "taskID": task.id.uuidString,
            "slotID": slots[0].id.uuidString, "dateKey": DateKey(containing: now).stringValue
        ]))
        let coordinator = NotificationCoordinator(store: store, enabled: false)
        await coordinator.handleResponse(actionIdentifier: NotificationBudget.doneActionIdentifier,
            info: info, title: task.title, subtitle: "09:00")
        XCTAssertEqual(store.data.checkIns.count, 1)
        XCTAssertEqual(store.data.checkIns.first?.slotID, slots[0].id)
        XCTAssertEqual(store.data.checkIns.first?.source, .notification)
        let today = TodayPresentationBuilder.build(data: store.data, now: now)
        XCTAssertEqual(today.rows.first { $0.slot.id == slots[0].id }?.state, .done)
        XCTAssertNotEqual(today.rows.first { $0.slot.id == slots[1].id }?.state, .done)
    }

    func testSummaryUsesLiveRemainingAndIsOutsideRegularBudget() throws {
        let scheduler = NotificationScheduler()
        let now = DemoData.now()
        var data = DemoData.make()
        XCTAssertNil(scheduler.summaryRequest(data: data, now: now))
        var settings = AppSettings()
        settings.dailySummaryEnabled = true
        settings.soundEnabled = false
        scheduler.configure(settings: settings)
        let summary = try XCTUnwrap(scheduler.summaryRequest(data: data, now: now))
        XCTAssertEqual(summary.identifier, "dailo.summary")
        XCTAssertEqual(summary.content.body, "今天还有 3 件没做")
        XCTAssertNil(summary.content.sound)
        let task = data.tasks[3]
        data.checkIns.append(CheckIn(taskID: task.id, slotID: task.slots[0].id,
            dateKey: DateKey(containing: now), completedAt: now, source: .app))
        XCTAssertEqual(scheduler.summaryRequest(data: data, now: now)?.content.body, "今天还有 2 件没做")
        let decision = NotificationReschedulePolicy.decide(pending: [
            PendingNotificationSnapshot(identifier: summary.identifier, fireDate: now)
        ])
        XCTAssertEqual(decision.regularCapacity, 60)
        XCTAssertNil(scheduler.summaryRequest(data: .empty, now: now))
    }
}
