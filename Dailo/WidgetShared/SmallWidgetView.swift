import SwiftUI

struct SmallWidgetView: View {
    let snapshot: WidgetSnapshot

    var body: some View {
        let model = WidgetModel(snapshot: snapshot)
        Group {
            if model.isEmpty {
                WidgetEmptyState()
            } else {
                VStack(alignment: .leading, spacing: 0) {
                    Text("今天 · \(snapshot.todayCompleted)/\(snapshot.todayTotal)")
                        .font(DailoFont.widgetEyebrow)
                        .foregroundStyle(Color.dailoMuted)
                    Text(model.remainingText)
                        .font(DailoFont.widgetSmallNumber)
                        .foregroundStyle(Color.dailoInk)
                        .padding(.top, DailoMetrics.widgetSmallTitleTop)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    Spacer(minLength: 0)
                    if let next = model.nextText {
                        Text(next)
                            .font(DailoFont.widgetSmallNext)
                            .foregroundStyle(Color.dailoMuted)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                            .padding(.bottom, DailoMetrics.widgetSmallNextBottom)
                    }
                }
            }
        }
        .padding(DailoMetrics.widgetSmallPadding)
        .dailoWidgetBackground()
    }
}
