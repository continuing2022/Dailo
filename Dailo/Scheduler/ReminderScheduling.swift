import Foundation

protocol ReminderScheduling: Sendable {
    func reschedulePending(for data: DailoData, from now: Date) async throws
}

struct DeferredReminderScheduler: ReminderScheduling {
    func reschedulePending(for data: DailoData, from now: Date) async throws {
        _ = data
        _ = now
    }
}
