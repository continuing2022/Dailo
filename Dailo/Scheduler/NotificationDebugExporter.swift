import Foundation
import OSLog
import UserNotifications

private struct NotificationDump: Encodable {
    let count: Int
    let requests: [NotificationDumpEntry]
}

private struct NotificationDumpEntry: Encodable {
    let id: String
    let title: String
    let subtitle: String
    let fireDate: String?
    let taskID: String?
    let slotID: String?
    let dateKey: String?
}

@MainActor
enum NotificationDebugExporter {
    private static let logger = Logger(subsystem: "com.dailo.app", category: "notification-dump")

    static func dump(center: UNUserNotificationCenter = .current(), filename: String = "pending.json") async {
        let pending = await center.pendingNotificationRequests()
            .filter { $0.identifier.hasPrefix(NotificationBudget.identifierPrefix) }
        let formatter = ISO8601DateFormatter()
        let entries = pending.map { request in
            let info = reminderInfo(from: request.content.userInfo)
            return NotificationDumpEntry(
                id: request.identifier,
                title: request.content.title,
                subtitle: request.content.subtitle,
                fireDate: fireDate(for: request).map(formatter.string(from:)),
                taskID: info?.taskID.uuidString,
                slotID: info?.slotID.uuidString,
                dateKey: info?.dateKey.stringValue
            )
        }.sorted { ($0.fireDate ?? "") < ($1.fireDate ?? "") }
        let payload = NotificationDump(count: entries.count, requests: entries)

        do {
            let directory = try dumpDirectory()
            let url = directory.appendingPathComponent(filename)
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            try encoder.encode(payload).write(to: url, options: .atomic)
            logger.info("Notification dump written to \(url.path, privacy: .public)")
            print("Notification dump: \(url.path)")
        } catch {
            logger.error("Notification dump failed: \(error.localizedDescription)")
        }
    }

    private static func dumpDirectory() throws -> URL {
        let base = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        let directory = base.appendingPathComponent("Notifications", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory
    }

    private static func fireDate(for request: UNNotificationRequest) -> Date? {
        if let trigger = request.trigger as? UNCalendarNotificationTrigger {
            return trigger.nextTriggerDate()
        }
        if let trigger = request.trigger as? UNTimeIntervalNotificationTrigger {
            return trigger.nextTriggerDate()
        }
        return nil
    }
}
