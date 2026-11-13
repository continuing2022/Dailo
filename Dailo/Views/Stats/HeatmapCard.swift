import SwiftUI

struct HeatmapCard: View {
    let days: [HeatmapDay]
    let today: DateKey

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("完成情况")
                    .font(DailoFont.sectionTitle)
                    .foregroundStyle(Color.dailoInk)
                Spacer()
                Text(monthRange)
                    .font(DailoFont.statFoot)
                    .foregroundStyle(Color.dailoFaint)
            }
            HStack(alignment: .top, spacing: DailoMetrics.heatmapLabelGap) {
                weekdayLabels
                heatmapGrid
            }
            .padding(.top, DailoMetrics.heatmapTop)
            legend
                .padding(.top, DailoMetrics.heatmapLegendTop)
        }
        .padding(DailoMetrics.statCardPadding)
        .background(
            Color.dailoCard,
            in: RoundedRectangle(cornerRadius: DailoMetrics.statCardCorner, style: .continuous)
        )
        .dailoCardShadow()
        .padding(.top, DailoMetrics.statsSectionTop)
    }

    private var weekdayLabels: some View {
        VStack(spacing: DailoMetrics.heatmapGap) {
            ForEach(Array(Weekday.ordered.enumerated()), id: \.offset) { index, weekday in
                Text(index.isMultiple(of: 2) ? weekday.shortChineseName : "")
                    .font(DailoFont.heatmapWeekday)
                    .foregroundStyle(Color.dailoFaint)
                    .frame(
                        width: DailoMetrics.heatmapLabelWidth,
                        height: DailoMetrics.heatmapCellSize
                    )
            }
        }
    }

    private var heatmapGrid: some View {
        HStack(spacing: DailoMetrics.heatmapGap) {
            ForEach(0..<8, id: \.self) { column in
                VStack(spacing: DailoMetrics.heatmapGap) {
                    ForEach(0..<7, id: \.self) { row in
                        heatmapCell(days[safe: column * 7 + row])
                    }
                }
            }
        }
    }

    private func heatmapCell(_ day: HeatmapDay?) -> some View {
        RoundedRectangle(cornerRadius: DailoMetrics.heatmapCellCorner, style: .continuous)
            .fill(color(for: day))
            .frame(width: DailoMetrics.heatmapCellSize, height: DailoMetrics.heatmapCellSize)
            .accessibilityLabel(accessibilityLabel(for: day))
    }

    private var legend: some View {
        HStack(spacing: DailoMetrics.heatmapLegendGap) {
            Text("少")
            ForEach([0.0, 0.2, 0.45, 0.75, 1.0], id: \.self) { ratio in
                RoundedRectangle(cornerRadius: DailoMetrics.heatmapLegendCorner)
                    .fill(color(ratio: ratio))
                    .frame(width: DailoMetrics.heatmapLegendSize, height: DailoMetrics.heatmapLegendSize)
            }
            Text("多")
        }
        .font(DailoFont.legend)
        .foregroundStyle(Color.dailoFaint)
        .frame(maxWidth: .infinity, alignment: .trailing)
    }

    private var monthRange: String {
        guard let first = days.first else { return "" }
        return first.dateKey.month == today.month
            ? "\(today.month)月"
            : "\(first.dateKey.month)月 — \(today.month)月"
    }

    private func color(for day: HeatmapDay?) -> Color {
        guard let day, !day.isFuture else { return .clear }
        return color(ratio: day.ratio)
    }

    private func color(ratio: Double) -> Color {
        if ratio <= 0 { return .dailoHeatmapEmpty }
        if ratio < 0.3 { return .dailoMint.opacity(DailoMetrics.heatmapLowOpacity) }
        if ratio < 0.6 { return .dailoMint.opacity(DailoMetrics.heatmapMidOpacity) }
        if ratio < 1 { return .dailoMint.opacity(DailoMetrics.heatmapHighOpacity) }
        return .dailoInk
    }

    private func accessibilityLabel(for day: HeatmapDay?) -> String {
        guard let day else { return "无日期" }
        if day.isFuture { return "\(day.dateKey.month)月\(day.dateKey.day)日，未来日期" }
        return "\(day.dateKey.month)月\(day.dateKey.day)日，完成 \(day.completed) 项，共 \(day.scheduled) 项"
    }
}

private extension Array {
    subscript(safe index: Index) -> Element? { indices.contains(index) ? self[index] : nil }
}
