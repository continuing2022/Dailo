import Foundation
import SwiftUI
import UniformTypeIdentifiers

enum DataBackup {
    static func encode(_ data: DailoData) throws -> Data {
        let encoder = WidgetStorage.encoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(data)
    }

    static func decode(_ bytes: Data) throws -> DailoData {
        let data = try WidgetStorage.decoder().decode(DailoData.self, from: bytes)
        guard data.schemaVersion == DailoData.currentSchemaVersion else {
            throw StoreReadError.unsupportedSchema(data.schemaVersion)
        }
        let taskIDs = Set(data.tasks.map(\.id))
        guard taskIDs.count == data.tasks.count,
              data.tasks.allSatisfy({ task in
                  !task.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                      && !task.slots.isEmpty && Set(task.slots.map(\.id)).count == task.slots.count
                      && task.slots.allSatisfy {
                          (0...23).contains($0.hour) && (0...59).contains($0.minute)
                      }
              }),
              data.checkIns.allSatisfy({ record in
                  data.tasks.contains { task in
                      task.id == record.taskID && (record.slotID == nil || task.slots.contains { $0.id == record.slotID })
                  }
              }) else { throw BackupError.invalidData }
        return data
    }

    static func filename(now: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyyMMdd"
        return "dailo-backup-\(formatter.string(from: now)).json"
    }
}

enum BackupError: LocalizedError {
    case invalidData
    var errorDescription: String? { "备份中的事项或打卡记录无效" }
}

struct BackupDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    var bytes: Data

    init(data: DailoData) throws { bytes = try DataBackup.encode(data) }
    init(configuration: ReadConfiguration) throws {
        guard let bytes = configuration.file.regularFileContents else { throw BackupError.invalidData }
        self.bytes = bytes
    }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: bytes)
    }
}
