import SwiftUI

struct TaskRatesCard: View {
    let rates: [TaskCompletionRate]

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("按事项")
                    .font(DailoFont.sectionTitle)
                    .foregroundStyle(Color.dailoInk)
                Spacer()
                Text("完成率")
                    .font(DailoFont.statFoot)
                    .foregroundStyle(Color.dailoFaint)
            }
            .padding(.bottom, DailoMetrics.rateHeaderBottom)
            if rates.isEmpty {
                Text("暂无事项数据")
                    .font(DailoFont.secondary)
                    .foregroundStyle(Color.dailoFaint)
                    .frame(maxWidth: .infinity)
                    .padding(.top, DailoMetrics.rateListTop)
            } else {
                VStack(spacing: DailoMetrics.rateListGap) {
                    ForEach(rates) { rate in rateRow(rate) }
                }
                .padding(.top, DailoMetrics.rateListTop)
            }
        }
        .padding(DailoMetrics.statCardPadding)
        .background(
            Color.dailoCard,
            in: RoundedRectangle(cornerRadius: DailoMetrics.statCardCorner, style: .continuous)
        )
        .dailoCardShadow()
        .padding(.top, DailoMetrics.statsSectionTop)
    }

    private func rateRow(_ rate: TaskCompletionRate) -> some View {
        HStack(spacing: DailoMetrics.rateRowGap) {
            Image(systemName: rate.task.iconName)
                .font(.system(size: DailoMetrics.rateIconSymbol))
                .frame(width: DailoMetrics.rateIconSize, height: DailoMetrics.rateIconSize)
                .background(
                    rate.task.colorName.color,
                    in: RoundedRectangle(cornerRadius: DailoMetrics.rateIconCorner)
                )
            VStack(alignment: .leading, spacing: DailoMetrics.detailTop) {
                Text(rate.task.title)
                    .font(DailoFont.rateName)
                    .lineLimit(1)
                Text("连续 \(rate.streak) 天")
                    .font(DailoFont.statFoot)
                    .foregroundStyle(Color.dailoFaint)
            }
            .frame(width: DailoMetrics.rateNameWidth, alignment: .leading)
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.dailoLine)
                    Capsule()
                        .fill(Color.dailoInk)
                        .frame(width: proxy.size.width * rate.ratio)
                }
            }
            .frame(height: DailoMetrics.rateTrackHeight)
            Text("\(Int((rate.ratio * 100).rounded()))%")
                .font(DailoFont.ratePercent)
                .foregroundStyle(Color.dailoMuted)
                .monospacedDigit()
                .frame(width: DailoMetrics.ratePercentWidth, alignment: .trailing)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(rate.task.title)，完成率 \(Int((rate.ratio * 100).rounded()))%，连续 \(rate.streak) 天")
    }
}
