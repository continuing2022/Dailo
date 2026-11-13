import Foundation

enum WidgetStorage {
    static let appGroupIdentifier = "group.com.dailo.app"

    static func directory(fileManager: FileManager = .default) -> URL {
        fileManager.containerURL(forSecurityApplicationGroupIdentifier: appGroupIdentifier)
            ?? fileManager.urls(for: .documentDirectory, in: .userDomainMask).first
            ?? fileManager.temporaryDirectory.appendingPathComponent("Dailo", isDirectory: true)
    }

    static func storeURL(fileManager: FileManager = .default) -> URL {
        directory(fileManager: fileManager).appendingPathComponent("store.json")
    }

    static func snapshotURL(fileManager: FileManager = .default) -> URL {
        directory(fileManager: fileManager).appendingPathComponent("snapshot.json")
    }

    static func decoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }

    static func encoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys]
        return encoder
    }
}
