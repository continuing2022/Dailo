import SwiftUI

struct StreakCards: View {
    let current: Int
    let best: Int
    let bestDate: DateKey?

    var body: some View {
        HStack(spacing: DailoMetrics.statCardGap) {
            card(
                title: "当前连续",
                value: current,
                foot: "全局连续",
                dark: true
            )
            card(
                title: "最佳纪录",
                value: best,
                foot: bestDate.map { "\($0.month) 月 \($0.day) 日刷新" } ?? "尚无纪录",
                dark: false
            )
        }
        .padding(.top, DailoMetrics.statHeroTop)
    }

    private func card(title: String, value: Int, foot: String, dark: Bool) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title)
                .font(DailoFont.statLabel)
                .foregroundStyle(dark ? Color.white.opacity(DailoMetrics.heroSecondaryOpacity) : Color.dailoMuted)
            HStack(alignment: .firstTextBaseline, spacing: DailoMetrics.statNumberGap) {
                Text("\(value)")
                    .font(DailoFont.statNumber)
                    .tracking(DailoFont.heroNumberTracking)
                Text("天")
                    .font(DailoFont.statUnit)
            }
            .monospacedDigit()
            .padding(.top, DailoMetrics.statNumberTop)
            HStack(spacing: DailoMetrics.heroChipGap) {
                if dark { DailoFlame(size: DailoMetrics.heroFlameSize) }
                Text(foot)
                    .font(DailoFont.statFoot)
                    .foregroundStyle(dark ? Color.white.opacity(DailoMetrics.heroFractionOpacity) : Color.dailoFaint)
                    .lineLimit(1)
            }
            .padding(.top, DailoMetrics.statFootTop)
        }
        .foregroundStyle(dark ? Color.white : Color.dailoInk)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(DailoMetrics.statCardPadding)
        .background(
            dark ? Color.dailoDark : Color.dailoCard,
            in: RoundedRectangle(cornerRadius: DailoMetrics.statCardCorner, style: .continuous)
        )
        .dailoCardShadow()
    }
}
