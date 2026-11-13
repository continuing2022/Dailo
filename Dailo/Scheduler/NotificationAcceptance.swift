import Foundation
import UserNotifications

@MainActor
enum NotificationAcceptance {
    static func run(store: Store, coordinator: NotificationCoordinator) async {
        do {
            let center = UNUserNotificationCenter.current()
            let before = await center.pendingNotificationRequests()
            guard let deleteID = before.compactMap({ reminderInfo(from: $0.content.userInfo)?.taskID }).first else {
                print("Notification acceptance: no pending reminders")
                return
            }
            let deleteBefore = before.filter { reminderInfo(from: $0.content.userInfo)?.taskID == deleteID }.count
            try store.deleteTask(id: deleteID)
            await coordinator.rescheduleNow()
            let afterDelete = await center.pendingNotificationRequests()
            await NotificationDebugExporter.dump(filename: "after-delete.json")
            guard let archiveID = afterDelete.compactMap({ reminderInfo(from: $0.content.userInfo)?.taskID }).first,
                  var task = store.data.tasks.first(where: { $0.id == archiveID }) else { return }
            let archiveBefore = afterDelete.filter { reminderInfo(from: $0.content.userInfo)?.taskID == archiveID }.count
            task.isArchived = true
            try store.upsertTask(task)
            await coordinator.rescheduleNow()
            let afterArchive = await center.pendingNotificationRequests()
            await NotificationDebugExporter.dump(filename: "after-archive.json")
            try store.importData(.empty)
            await coordinator.rescheduleNow()
            let afterClear = await center.pendingNotificationRequests()
            let result: [String: Int] = [
                "before": before.count, "afterDelete": afterDelete.count, "afterArchive": afterArchive.count,
                "deletedTaskBefore": deleteBefore,
                "deletedTaskAfter": afterDelete.filter { reminderInfo(from: $0.content.userInfo)?.taskID == deleteID }.count,
                "archivedTaskBefore": archiveBefore,
                "archivedTaskAfter": afterArchive.filter { reminderInfo(from: $0.content.userInfo)?.taskID == archiveID }.count,
                "afterClear": afterClear.count
            ]
            let directory = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
                ?? FileManager.default.temporaryDirectory
            try JSONEncoder().encode(result).write(to: directory.appendingPathComponent("notification-acceptance.json"))
            await NotificationDebugExporter.dump(filename: "after-clear.json")
        } catch { print("Notification acceptance failed: \(error.localizedDescription)") }
    }
}
