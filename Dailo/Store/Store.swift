import Foundation
import Combine

struct StoreIssue: Identifiable, Sendable, Equatable {
    let id: UUID
    let message: String
    let occurredAt: Date

    init(id: UUID = UUID(), message: String, occurredAt: Date) {
        self.id = id
        self.message = message
        self.occurredAt = occurredAt
    }
}

@MainActor
final class Store: ObservableObject {
    static let appGroupIdentifier = "group.com.dailo.app"

    @Published private(set) var data: DailoData = .empty
    @Published private(set) var issues: [StoreIssue] = []

    let nowProvider: any NowProvider
    let storageURL: URL
    private let fileManager: FileManager
    private let demoMarkerURL: URL
    private var notificationMutationHandler: (() -> Void)?
    private var firstTaskSavedHandler: (() -> Void)?

    init(
        storageURL: URL? = nil,
        nowProvider: any NowProvider = SystemNowProvider(),
        demoMode: Bool = false,
        fileManager: FileManager = .default
    ) {
        self.nowProvider = nowProvider
        self.fileManager = fileManager
        let standardURL = storageURL ?? Self.defaultStorageURL(fileManager: fileManager)
        let resolvedURL = demoMode && storageURL == nil
            ? standardURL.deletingLastPathComponent().appendingPathComponent("store-demo.json")
            : standardURL
        self.storageURL = resolvedURL
        demoMarkerURL = resolvedURL.deletingPathExtension().appendingPathExtension("seeded")
        prepareDirectory()
        load()
        if demoMode { seedDemoDataIfNeeded() }
    }

    var now: Date { nowProvider.now }

    func configureNotificationHooks(
        onMutation: @escaping () -> Void,
        onFirstTaskSaved: @escaping () -> Void
    ) {
        notificationMutationHandler = onMutation
        firstTaskSavedHandler = onFirstTaskSaved
    }

    func replaceData(_ newData: DailoData) {
        data = newData
    }

    @discardableResult
    func checkIn(
        taskID: UUID,
        slotID: UUID,
        dateKey: DateKey,
        completedAt: Date,
        source: CheckIn.Source = .app
    ) throws -> Bool {
        try validate(taskID: taskID, slotID: slotID)
        let exists = data.checkIns.contains {
            $0.matches(taskID: taskID, slotID: slotID, dateKey: dateKey)
        }
        guard !exists else { return false }
        data.checkIns.append(
            CheckIn(
                taskID: taskID,
                slotID: slotID,
                dateKey: dateKey,
                completedAt: completedAt,
                source: source
            )
        )
        data.version += 1
        try save()
        notificationMutationHandler?()
        return true
    }

    @discardableResult
    func cancelCheckIn(taskID: UUID, slotID: UUID, dateKey: DateKey) throws -> Bool {
        let originalCount = data.checkIns.count
        data.checkIns.removeAll {
            $0.matches(taskID: taskID, slotID: slotID, dateKey: dateKey)
        }
        guard data.checkIns.count != originalCount else { return false }
        data.version += 1
        try save()
        notificationMutationHandler?()
        return true
    }

    @discardableResult
    func toggleCheckIn(
        taskID: UUID,
        slotID: UUID,
        dateKey: DateKey,
        completedAt: Date,
        source: CheckIn.Source = .app
    ) throws -> Bool {
        let isDone = data.checkIns.contains {
            $0.matches(taskID: taskID, slotID: slotID, dateKey: dateKey)
        }
        if isDone {
            try cancelCheckIn(taskID: taskID, slotID: slotID, dateKey: dateKey)
            return false
        }
        try checkIn(
            taskID: taskID,
            slotID: slotID,
            dateKey: dateKey,
            completedAt: completedAt,
            source: source
        )
        return true
    }

    func upsertTask(_ task: ReminderTask) throws {
        let wasEmpty = data.tasks.isEmpty
        let originalData = data
        if let index = data.tasks.firstIndex(where: { $0.id == task.id }) {
            data.tasks[index] = task
        } else {
            data.tasks.append(task)
        }
        data.version += 1
        do {
            try save()
        } catch {
            data = originalData
            throw error
        }
        notificationMutationHandler?()
        if wasEmpty { firstTaskSavedHandler?() }
    }

    func deleteTask(id: UUID) throws {
        let hadTask = data.tasks.contains { $0.id == id }
        guard hadTask else { return }
        data.tasks.removeAll { $0.id == id }
        data.checkIns.removeAll { $0.taskID == id }
        data.version += 1
        try save()
        notificationMutationHandler?()
    }

    func save() throws {
        do {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.sortedKeys]
            encoder.dateEncodingStrategy = .iso8601
            let encoded = try encoder.encode(data)
            try encoded.write(to: storageURL, options: .atomic)
        } catch {
            record("保存数据失败：\(error.localizedDescription)")
            throw error
        }
    }

    func load() {
        guard fileManager.fileExists(atPath: storageURL.path) else {
            data = .empty
            return
        }
        do {
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            let decoded = try decoder.decode(DailoData.self, from: Data(contentsOf: storageURL))
            guard decoded.schemaVersion == DailoData.currentSchemaVersion else {
                throw StoreReadError.unsupportedSchema(decoded.schemaVersion)
            }
            data = decoded
        } catch {
            recoverCorruptFile(reason: error)
        }
    }

    private func seedDemoDataIfNeeded() {
        guard !fileManager.fileExists(atPath: demoMarkerURL.path) else { return }
        data = DemoData.make()
        do {
            try save()
            try Data().write(to: demoMarkerURL, options: .atomic)
        } catch {
            record("演示数据初始化失败：\(error.localizedDescription)")
        }
    }

    private func recoverCorruptFile(reason: Error) {
        let timestamp = Int(now.timeIntervalSince1970)
        let backupURL = storageURL.deletingLastPathComponent()
            .appendingPathComponent("store.corrupt-\(timestamp).json")
        do {
            if fileManager.fileExists(atPath: backupURL.path) {
                try fileManager.removeItem(at: backupURL)
            }
            try fileManager.moveItem(at: storageURL, to: backupURL)
            record("数据文件无法读取，已备份为 \(backupURL.lastPathComponent)：\(reason.localizedDescription)")
        } catch {
            record("数据文件无法读取且备份失败：\(error.localizedDescription)")
        }
        data = .empty
    }

    private func prepareDirectory() {
        do {
            try fileManager.createDirectory(
                at: storageURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
        } catch {
            record("创建存储目录失败：\(error.localizedDescription)")
        }
    }

    private func record(_ message: String) {
        issues.append(StoreIssue(message: message, occurredAt: now))
    }

    private func validate(taskID: UUID, slotID: UUID) throws {
        guard let task = data.tasks.first(where: { $0.id == taskID }) else {
            throw StoreMutationError.taskNotFound
        }
        guard task.slots.contains(where: { $0.id == slotID }) else {
            throw StoreMutationError.slotNotFound
        }
    }

    private static func defaultStorageURL(fileManager: FileManager) -> URL {
        let directory = fileManager.containerURL(forSecurityApplicationGroupIdentifier: appGroupIdentifier)
            ?? fileManager.urls(for: .documentDirectory, in: .userDomainMask).first
            ?? fileManager.temporaryDirectory.appendingPathComponent("Dailo", isDirectory: true)
        return directory.appendingPathComponent("store.json")
    }
}

private enum StoreMutationError: LocalizedError {
    case taskNotFound
    case slotNotFound

    var errorDescription: String? {
        switch self {
        case .taskNotFound: "事项不存在"
        case .slotNotFound: "提醒时间点不存在"
        }
    }
}

private enum StoreReadError: LocalizedError {
    case unsupportedSchema(Int)

    var errorDescription: String? {
        switch self {
        case let .unsupportedSchema(version):
            "不支持的数据版本 \(version)"
        }
    }
}
