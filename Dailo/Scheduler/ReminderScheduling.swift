import Foundation

@MainActor
protocol ReminderScheduling: AnyObject {
    func bootstrap()
    func reschedulePending(for data: DailoData, from now: Date) async throws
}
