import SwiftUI

struct WidgetTaskRow: View {
    let item: WidgetItem
    let isLarge: Bool

    var body: some View {
        HStack(spacing: DailoMetrics.widgetRowGap) {
            Text(item.time)
                .font(DailoFont.widgetTime)
                .foregroundStyle(Color.dailoMuted)
                .monospacedDigit()
                .frame(width: DailoMetrics.widgetTimeWidth, alignment: .leading)
            Image(systemName: item.iconName)
                .font(.system(size: DailoMetrics.widgetIconSymbol, weight: .medium))
                .foregroundStyle(Color.dailoInk)
                .frame(
                    width: isLarge ? DailoMetrics.widgetLargeIconSize : DailoMetrics.widgetIconSize,
                    height: isLarge ? DailoMetrics.widgetLargeIconSize : DailoMetrics.widgetIconSize
                )
                .background(
                    Color.dailoTaskColor(named: item.colorName),
                    in: RoundedRectangle(
                        cornerRadius: DailoMetrics.widgetIconCorner,
                        style: .continuous
                    )
                )
            Text(item.title)
                .font(isLarge ? DailoFont.widgetLargeRowTitle : DailoFont.widgetRowTitle)
                .foregroundStyle(item.isDone ? Color.dailoMuted : Color.dailoInk)
                .lineLimit(1)
            Spacer(minLength: 0)
            WidgetCheckCircle(item: item)
        }
        .frame(height: isLarge ? DailoMetrics.widgetLargeRowHeight : DailoMetrics.widgetRowHeight)
    }
}

private struct WidgetCheckCircle: View {
    let item: WidgetItem

    var body: some View {
        if item.isDone {
            Image(systemName: "checkmark")
                .font(.system(size: DailoMetrics.widgetCheckSize, weight: .bold))
                .foregroundStyle(Color.white)
                .frame(width: DailoMetrics.widgetStatusSize, height: DailoMetrics.widgetStatusSize)
                .background(Color.dailoInk, in: Circle())
        } else {
#if DAILO_WIDGET_EXTENSION
            Button(intent: CheckInIntent(taskID: item.taskID, slotID: item.slotID)) {
                emptyCircle
            }
            .buttonStyle(.plain)
            .accessibilityLabel("打卡：\(item.title) \(item.time)")
#else
            emptyCircle
#endif
        }
    }

    private var emptyCircle: some View {
        Circle()
            .stroke(
                item.isMissed ? Color.dailoPeach : Color.dailoLine2,
                lineWidth: DailoMetrics.widgetStatusStroke
            )
            .frame(
                width: DailoMetrics.widgetStatusSize,
                height: DailoMetrics.widgetStatusSize
            )
    }
}

struct WidgetEmptyState: View {
    var body: some View {
        VStack(alignment: .leading, spacing: DailoMetrics.widgetEmptySpacing) {
            Text("今天没有安排")
                .font(DailoFont.widgetEmptyTitle)
                .foregroundStyle(Color.dailoInk)
            Text("点开 Dailo 添加")
                .font(DailoFont.widgetEmptyHint)
                .foregroundStyle(Color.dailoMuted)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }
}

extension View {
    func dailoWidgetBackground() -> some View {
        containerBackground(for: .widget) {
            Color.dailoCard.opacity(DailoMetrics.widgetBackgroundOpacity)
        }
        .widgetURL(URL(string: "dailo://today"))
    }
}
