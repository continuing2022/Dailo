import SwiftUI
import UIKit

struct NotificationPermissionBanner: View {
    var body: some View {
        HStack(spacing: DailoMetrics.bannerGap) {
            Image(systemName: "bell.slash")
                .font(.system(size: DailoMetrics.bannerSymbolSize, weight: .semibold))
            Text("通知已关闭，到点不会提醒")
                .font(DailoFont.secondary)
            Spacer(minLength: 0)
            Button("去设置", action: openSettings)
                .font(DailoFont.badge)
                .foregroundStyle(Color.dailoInk)
        }
        .foregroundStyle(Color.dailoInk)
        .padding(.horizontal, DailoMetrics.bannerHorizontal)
        .frame(minHeight: DailoMetrics.bannerHeight)
        .background(Color.dailoButter, in: RoundedRectangle(cornerRadius: DailoMetrics.bannerCorner))
        .accessibilityElement(children: .combine)
    }

    private func openSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }
}
