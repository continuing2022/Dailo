import SwiftUI

struct FloatingTabBar: View {
    @Binding var selection: AppTab

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AppTab.allCases, id: \.rawValue) { tab in
                Button {
                    selection = tab
                } label: {
                    VStack(spacing: DailoMetrics.tabGap) {
                        Image(systemName: tab.symbol)
                            .font(.system(size: DailoMetrics.tabSymbolSize, weight: .regular))
                        Text(tab.title)
                            .font(DailoFont.tabLabel)
                    }
                    .foregroundStyle(selection == tab ? Color.dailoInk : Color.dailoFaint)
                    .frame(maxWidth: .infinity)
                    .frame(height: DailoMetrics.tabItemHeight)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(tab.title)
            }
        }
        .padding(.horizontal, DailoMetrics.tabHorizontalPadding)
        .frame(height: DailoMetrics.tabHeight)
        .background {
            RoundedRectangle(cornerRadius: DailoMetrics.tabCorner, style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay {
                    RoundedRectangle(cornerRadius: DailoMetrics.tabCorner, style: .continuous)
                        .fill(Color.dailoCard.opacity(DailoMetrics.tabOpacity))
                }
                .overlay {
                    RoundedRectangle(cornerRadius: DailoMetrics.tabCorner, style: .continuous)
                        .stroke(Color.white.opacity(DailoMetrics.glowOpacity), lineWidth: DailoMetrics.tabBorder)
                }
        }
        .shadow(
            color: Color.dailoInk.opacity(DailoMetrics.tabShadowOpacity),
            radius: DailoMetrics.tabShadowRadius,
            y: DailoMetrics.tabShadowY
        )
    }
}
