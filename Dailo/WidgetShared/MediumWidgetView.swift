import SwiftUI

struct MediumWidgetView: View {
    let snapshot: WidgetSnapshot

    var body: some View {
        let model = WidgetModel(snapshot: snapshot)
        Group {
            if model.isEmpty {
                WidgetEmptyState()
            } else {
                VStack(spacing: 0) {
                    HStack(alignment: .firstTextBaseline, spacing: DailoMetrics.widgetHeaderGap) {
                        Text("今天")
                            .font(DailoFont.widgetTitle)
                            .foregroundStyle(Color.dailoInk)
                        Text("\(model.completedText) 已完成")
                            .font(DailoFont.widgetProgress)
                            .foregroundStyle(Color.dailoMuted)
                        Spacer()
                        HStack(spacing: DailoMetrics.widgetHeaderGap / 2) {
                            DailoFlame(size: DailoMetrics.heroFlameSize)
                            Text("\(snapshot.streak) 天")
                        }
                        .font(DailoFont.widgetProgress)
                        .foregroundStyle(Color.dailoMuted)
                    }
                    .padding(.bottom, DailoMetrics.widgetHeaderBottom)
                    ForEach(Array(pendingItems(from: model).prefix(2))) { item in
                        WidgetTaskRow(item: item, isLarge: false)
                    }
                    Spacer(minLength: 0)
                    footer(model: model)
                }
            }
        }
        .padding(.horizontal, DailoMetrics.widgetMediumHorizontal)
        .padding(.vertical, DailoMetrics.widgetMediumVertical)
        .dailoWidgetBackground()
    }

    private func footer(model: WidgetModel) -> some View {
        HStack {
            Text("还有 \(snapshot.remaining) 件待办")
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

    private func pendingItems(from model: WidgetModel) -> [WidgetItem] {
        let pending = model.items.filter { !$0.isDone }
        return pending.isEmpty ? model.items : pending
    }
}
