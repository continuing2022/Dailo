import SwiftUI
import UniformTypeIdentifiers

struct SettingsView: View {
    @EnvironmentObject private var store: Store
    @EnvironmentObject private var settingsStore: SettingsStore
    @EnvironmentObject private var coordinator: NotificationCoordinator
    @State private var document: BackupDocument?
    @State private var isExporting = false
    @State private var isImporting = false
    @State private var showImportConfirmation = false
    @State private var pendingImport: DailoData?
    @State private var showClearConfirmation = false
    @State private var message: String?

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                Text("Dailo \(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0")")
                    .font(DailoFont.eyebrow).foregroundStyle(Color.dailoMuted)
                Text("设置")
                    .font(DailoFont.pageTitle)
                    .tracking(DailoFont.pageTitleTracking)
                    .padding(.top, DailoMetrics.headerTitleTop)
                if coordinator.permissionState == .denied {
                    NotificationPermissionBanner().padding(.top, DailoMetrics.bannerTop)
                }
                SettingsNotifications()
                SettingsSection(title: "数据") {
                    Button(action: exportData) {
                        SettingsRow(title: "导出 JSON", symbol: "arrow.down.to.line") { SettingsChevron() }
                    }
                    SettingsDivider()
                    Button { isImporting = true } label: {
                        SettingsRow(title: "导入备份", symbol: "arrow.up.to.line") {
                            Text("可选").font(DailoFont.subtitle)
                            SettingsChevron()
                        }
                    }
                }
                SettingsSection(title: "关于") {
                    SettingsRow(title: "版本", symbol: "info.circle") {
                        Text(version).font(DailoFont.subtitle)
                    }
                    SettingsDivider()
                    SettingsRow(title: "数据存储") {
                        Text("仅本机").font(DailoFont.subtitle)
                    }
                }
                SettingsSection(title: "危险操作") {
                    Button(role: .destructive) { showClearConfirmation = true } label: {
                        SettingsRow(title: "清空全部数据", symbol: "trash", destructive: true) { EmptyView() }
                    }
                }
                if let error = settingsStore.errorMessage {
                    Text(error).font(DailoFont.secondary).foregroundStyle(Color.dailoDanger)
                        .padding(.top, DailoMetrics.subtitleTop)
                }
            }
            .buttonStyle(.plain)
            .padding(.horizontal, DailoMetrics.pageHorizontal)
            .padding(.top, DailoMetrics.pageTop)
            .padding(.bottom, DailoMetrics.bottomContentInset)
        }
        .fileExporter(isPresented: $isExporting, document: document, contentType: .json,
                      defaultFilename: DataBackup.filename(now: store.now)) { result in
            if case let .failure(error) = result { message = "导出失败：\(error.localizedDescription)" }
        }
        .fileImporter(isPresented: $isImporting, allowedContentTypes: [.json]) { result in
            receiveImport(result)
        }
        .confirmationDialog("会覆盖当前全部数据", isPresented: $showImportConfirmation, titleVisibility: .visible) {
            Button("导入并覆盖", role: .destructive) {
                if let data = pendingImport { replaceData(data) }
                pendingImport = nil
            }
            Button("取消", role: .cancel) { pendingImport = nil }
        } message: { Text("导入后无法撤销，建议先导出当前数据。") }
        .confirmationDialog("清空全部数据？", isPresented: $showClearConfirmation, titleVisibility: .visible) {
            Button("清空全部数据", role: .destructive) { replaceData(.empty) }
            Button("取消", role: .cancel) {}
        } message: { Text("所有事项、打卡记录和统计都会永久删除。") }
        .alert("数据操作", isPresented: Binding(
            get: { message != nil }, set: { if !$0 { message = nil } }
        )) {
            Button("好", role: .cancel) {}
        } message: { Text(message ?? "") }
    }

    private var version: String {
        let info = Bundle.main.infoDictionary ?? [:]
        return "\(info["CFBundleShortVersionString"] as? String ?? "1.0") (\(info["CFBundleVersion"] as? String ?? "1"))"
    }

    private func exportData() {
        do {
            document = try BackupDocument(data: store.data)
            isExporting = true
        } catch { message = "导出失败：\(error.localizedDescription)" }
    }

    private func receiveImport(_ result: Result<URL, Error>) {
        do {
            let url = try result.get()
            let accessed = url.startAccessingSecurityScopedResource()
            defer { if accessed { url.stopAccessingSecurityScopedResource() } }
            pendingImport = try DataBackup.decode(Data(contentsOf: url))
            showImportConfirmation = true
        } catch { message = "导入失败：\(error.localizedDescription)" }
    }

    private func replaceData(_ data: DailoData) {
        do {
            try store.importData(data)
            Task { await coordinator.rescheduleNow() }
        } catch { message = "保存失败：\(error.localizedDescription)" }
    }
}
