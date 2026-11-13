import SwiftUI

struct StatsView: View {
    @EnvironmentObject private var store: Store

    private var today: DateKey { DateKey(containing: store.now) }
    private var currentStreak: Int {
        let counts = DaySummary.counts(tasks: store.data.tasks, checkIns: store.data.checkIns, on: today)
        let through = counts.total > 0 && counts.completed == counts.total ? today : today.advanced(by: -1)
        return StreakCalculator.globalStreak(
            tasks: store.data.tasks,
            checkIns: store.data.checkIns,
            asOf: through
        )
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                Text("最近 8 周")
                    .font(DailoFont.eyebrow)
                    .foregroundStyle(Color.dailoMuted)
                Text("统计")
                    .font(DailoFont.pageTitle)
                    .tracking(DailoFont.pageTitleTracking)
                    .padding(.top, DailoMetrics.headerTitleTop)
                StreakCards(
                    current: currentStreak,
                    best: store.data.stats.bestStreak,
                    bestDate: store.data.stats.bestStreakDate
                )
                HeatmapCard(days: StatsCalculator.heatmap(data: store.data, today: today), today: today)
                TaskRatesCard(rates: StatsCalculator.taskRates(data: store.data, today: today))
            }
            .padding(.horizontal, DailoMetrics.pageHorizontal)
            .padding(.top, DailoMetrics.pageTop)
            .padding(.bottom, DailoMetrics.bottomContentInset)
        }
    }
}
