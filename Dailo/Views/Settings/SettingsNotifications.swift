import SwiftUI
import UIKit

struct SettingsNotifications: View {
    @EnvironmentObject private var settingsStore: SettingsStore
    @EnvironmentObject private var coordinator: NotificationCoordinator
    @State private var errorMessage: String?
    @State private var showBadgeGuidance = false

    var body: some View {
        SettingsSection(title: "提醒") {
            Button(action: openSystemSettings) {
                SettingsRow(title: "通知权限", symbol: "bell") {
                    HStack(spacing: DailoMetrics.settingsRowGap) {
                        HStack(spacing: DailoMetrics.detailGap) {
                            Circle()
                                .fill(permissionColor)
                                .frame(width: DailoMetrics.settingsStatusDot, height: DailoMetrics.settingsStatusDot)
                            Text(permissionText).font(DailoFont.subtitle)
                        }
                        HStack(spacing: DailoMetrics.detailGap) {
                            Text("去设置").font(DailoFont.secondary)
                            SettingsChevron()
                        }
                    }
                    .fixedSize(horizontal: true, vertical: false)
                }
            }
            SettingsDivider()
            toggle("提醒声音", keyPath: \.soundEnabled)
            SettingsDivider()
            toggle("App 图标角标", keyPath: \.badgeEnabled)
            SettingsDivider()
            toggle("每日总结", time: "21:00", keyPath: \.dailySummaryEnabled)
            SettingsDivider()
            Menu {
                ForEach(AppSettings.allowedSnoozeMinutes, id: \.self) { minutes in
                    Button("\(minutes) 分钟") { update { $0.snoozeMinutes = minutes } }
                }
            } label: {
                SettingsRow(title: "稍后提醒") {
                    Text("\(settingsStore.settings.snoozeMinutes) 分钟").font(DailoFont.subtitle)
                    SettingsChevron()
                }
            }
        }
        .buttonStyle(.plain)
        .task { await coordinator.refreshAuthorization() }
        .alert("保存设置失败", isPresented: Binding(
            get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } }
        )) {
            Button("好", role: .cancel) {}
        } message: { Text(errorMessage ?? "请重试") }
        .alert("到系统设置里允许角标", isPresented: $showBadgeGuidance) {
            Button("去设置", action: openSystemSettings)
            Button("稍后", role: .cancel) {}
        } message: { Text("Dailo 已请求过通知权限，请在系统设置里开启角标。") }
    }

    private var permissionText: String {
        switch coordinator.permissionState {
        case .unknown: "未请求"
        case .enabled: "已允许"
        case .denied: "已拒绝"
        }
    }

    private var permissionColor: Color {
        switch coordinator.permissionState {
        case .unknown: .dailoFaint
        case .enabled: .dailoSuccess
        case .denied: .dailoButter
        }
    }

    private func toggle(_ title: String, time: String? = nil, keyPath: WritableKeyPath<AppSettings, Bool>) -> some View {
        SettingsRow(title: title, time: time) {
            Toggle(title, isOn: Binding(
                get: { settingsStore.settings[keyPath: keyPath] },
                set: { value in
                    update { $0[keyPath: keyPath] = value }
                    if keyPath == \.badgeEnabled && value {
                        Task {
                            await coordinator.refreshAuthorization()
                            showBadgeGuidance = coordinator.permissionState != .unknown && !coordinator.badgeAllowed
                        }
                    }
                }
            ))
            .labelsHidden()
            .fixedSize()
            .tint(Color.dailoInk)
            .scaleEffect(DailoMetrics.settingsToggleScale, anchor: .trailing)
            .accessibilityLabel(title)
        }
    }

    private func update(_ change: (inout AppSettings) -> Void) {
        var settings = settingsStore.settings
        change(&settings)
        do {
            try settingsStore.update(settings)
            Task { await coordinator.settingsDidChange() }
        } catch { errorMessage = error.localizedDescription }
    }

    private func openSystemSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }
}
