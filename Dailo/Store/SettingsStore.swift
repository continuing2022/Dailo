import Combine
import Foundation

@MainActor
final class SettingsStore: ObservableObject {
    @Published private(set) var settings = AppSettings()
    @Published private(set) var errorMessage: String?
    let storageURL: URL

    init(storageURL: URL) {
        self.storageURL = storageURL
        guard FileManager.default.fileExists(atPath: storageURL.path) else { return }
        do {
            settings = try JSONDecoder().decode(AppSettings.self, from: Data(contentsOf: storageURL)).validated()
        } catch {
            errorMessage = "读取设置失败：\(error.localizedDescription)"
        }
    }

    func update(_ settings: AppSettings) throws {
        do {
            let validated = try settings.validated()
            try JSONEncoder().encode(validated).write(to: storageURL, options: .atomic)
            self.settings = validated
            errorMessage = nil
        } catch {
            errorMessage = "保存设置失败：\(error.localizedDescription)"
            throw error
        }
    }
}
