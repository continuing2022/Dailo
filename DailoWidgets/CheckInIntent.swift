import AppIntents
import WidgetKit

struct CheckInIntent: AppIntent {
    static let title: LocalizedStringResource = "完成事项"
    static let description = IntentDescription("从 Dailo 小组件完成一个提醒时间点")
    static let openAppWhenRun = false

    @Parameter(title: "事项") var taskID: String
    @Parameter(title: "时间点") var slotID: String

    init() {}

    init(taskID: UUID, slotID: UUID) {
        self.taskID = taskID.uuidString
        self.slotID = slotID.uuidString
    }

    func perform() async throws -> some IntentResult {
        guard let taskID = UUID(uuidString: taskID),
              let slotID = UUID(uuidString: slotID) else { return .result() }
        let didWrite = WidgetActionService.checkIn(
            taskID: taskID,
            slotID: slotID,
            now: Date()
        )
        if didWrite {
            WidgetCenter.shared.reloadAllTimelines()
        }
        return .result()
    }
}
