import SwiftUI

struct LargeWidgetView: View {
    let snapshot: WidgetSnapshot

    var body: some View {
        let model = WidgetModel(snapshot: snapshot)
        Group {
            if model.isEmpty {
                WidgetEmptyState()
            } else {
                VStack(spacing: 0) {
                    HStack(alignment: .bottom) {
                        VStack(alignment: .leading, spacing: 0) {
                            Text(model.dateText)
                                .font(DailoFont.widgetLargeDate)
                                .foregroundStyle(Color.dailoMuted)
                            Text("今天")
                                .font(DailoFont.widgetLargeTitle)
                                .foregroundStyle(Color.dailoInk)
                                .padding(.top, DailoMetrics.widgetLargeTitleTop)
                        }
                        Spacer()
                        Text("\(snapshot.todayCompleted) / \(snapshot.todayTotal)")
                            .font(DailoFont.widgetProgress)
                            .foregroundStyle(Color.dailoInk)
                            .padding(.horizontal, DailoMetrics.widgetProgressHorizontal)
                            .padding(.vertical, DailoMetrics.widgetProgressVertical)
                            .background(Color.dailoBg, in: Capsule())
                    }
                    .padding(.bottom, DailoMetrics.widgetLargeHeaderBottom)
                    ForEach(model.items.prefix(WidgetSnapshot.maximumVisibleItems)) { item in
                        WidgetTaskRow(item: item, isLarge: true)
                    }
                    Spacer(minLength: 0)
                    footer
                }
            }
        }
        .padding(.horizontal, DailoMetrics.widgetLargeHorizontal)
        .padding(.vertical, DailoMetrics.widgetLargeVertical)
        .dailoWidgetBackground()
    }

    private var footer: some View {
        HStack {
            HStack(spacing: DailoMetrics.widgetHeaderGap / 2) {
                DailoFlame(size: DailoMetrics.heroFlameSize)
                Text("连续 \(snapshot.streak) 天")
            }
            .foregroundStyle(Color.dailoMuted)
            Spacer()
            if let next = snapshot.nextItem {
                Text("下一件 \(next.time)")
                    .foregroundStyle(Color.dailoInk)
            }
        }
        .font(DailoFont.widgetFooter)
        .padding(.top, DailoMetrics.widgetFooterPaddingTop)
        .overlay(alignment: .top) {
            Rectangle().fill(Color.dailoLine).frame(height: DailoMetrics.separatorHeight)
        }
    }
}
