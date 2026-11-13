import SwiftUI
import UIKit

struct SettingsSection<Content: View>: View {
    let title: String
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: DailoMetrics.settingsHeaderBottom) {
            Text(title)
                .font(DailoFont.sectionTitle)
                .foregroundStyle(Color.dailoFaint)
                .padding(.horizontal, DailoMetrics.rowHorizontal)
            VStack(spacing: 0, content: content)
                .background(Color.dailoCard, in: RoundedRectangle(cornerRadius: DailoMetrics.groupCorner))
                .clipShape(RoundedRectangle(cornerRadius: DailoMetrics.groupCorner))
                .dailoCardShadow()
        }
        .padding(.top, DailoMetrics.settingsSectionTop)
    }
}

struct SettingsRow<Trailing: View>: View {
    let title: String
    var symbol: String? = nil
    var time: String? = nil
    var destructive = false
    var warning = false
    @ViewBuilder let trailing: () -> Trailing

    var body: some View {
        HStack(spacing: DailoMetrics.settingsRowGap) {
            if warning {
                Circle().fill(Color.dailoButter)
                    .frame(width: DailoMetrics.settingsStatusDot, height: DailoMetrics.settingsStatusDot)
            }
            if let symbol {
                Image(systemName: symbol)
                    .font(.system(size: DailoMetrics.settingsIconSymbol))
                    .frame(width: DailoMetrics.settingsIconSize, height: DailoMetrics.settingsIconSize)
                    .background(Color.dailoBg, in: RoundedRectangle(cornerRadius: DailoMetrics.settingsIconCorner))
            }
            Text(title).font(DailoFont.body)
            Spacer(minLength: DailoMetrics.detailGap)
            if let time {
                Text(time).font(DailoFont.subtitle).foregroundStyle(Color.dailoFaint)
                Spacer(minLength: DailoMetrics.detailGap)
            }
            trailing().foregroundStyle(Color.dailoFaint)
        }
        .foregroundStyle(destructive ? Color.dailoDanger : Color.dailoInk)
        .padding(.horizontal, DailoMetrics.settingsRowHorizontal)
        .frame(minHeight: DailoMetrics.settingsRowHeight)
        .contentShape(Rectangle())
    }
}

struct SettingsDivider: View {
    var body: some View {
        Color.dailoLine2.frame(height: DailoMetrics.separatorHeight)
    }
}

struct SettingsChevron: View {
    var body: some View {
        Image(systemName: "chevron.right")
            .font(.system(size: DailoMetrics.settingsChevronSize, weight: .semibold))
    }
}

struct BrandMark: View {
    var body: some View {
        Group {
            if let url = Bundle.main.url(forResource: "BrandIcon", withExtension: "png"),
               let icon = UIImage(contentsOfFile: url.path) {
                Image(uiImage: icon).resizable()
            } else {
                Image(systemName: "checkmark.square.fill").resizable()
            }
        }
        .frame(width: DailoMetrics.settingsIconSize, height: DailoMetrics.settingsIconSize)
        .clipShape(RoundedRectangle(cornerRadius: DailoMetrics.settingsIconCorner))
        .accessibilityLabel("Dailo 图标")
    }
}
