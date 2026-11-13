import SwiftUI

struct TaskListRow: View {
    let task: ReminderTask

    var body: some View {
        HStack(spacing: DailoMetrics.taskListRowGap) {
            Image(systemName: task.iconName)
                .font(.system(size: DailoMetrics.symbolSize, weight: .regular))
                .foregroundStyle(Color.dailoInk)
                .frame(
                    width: DailoMetrics.taskListIconSize,
                    height: DailoMetrics.taskListIconSize
                )
                .background(
                    task.colorName.color,
                    in: RoundedRectangle(
                        cornerRadius: DailoMetrics.taskListIconCorner,
                        style: .continuous
                    )
                )
            VStack(alignment: .leading, spacing: DailoMetrics.taskListSubtitleTop) {
                Text(task.title)
                    .font(DailoFont.cardTitle)
                    .tracking(DailoFont.cardTitleTracking)
                    .foregroundStyle(Color.dailoInk)
                Text(TaskSummaryFormatter.summary(for: task))
                    .font(DailoFont.secondary)
                    .foregroundStyle(Color.dailoMuted)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Image(systemName: "chevron.right")
                .font(.system(size: DailoMetrics.taskListChevronSize, weight: .regular))
                .foregroundStyle(Color.dailoFaint)
        }
        .padding(.horizontal, DailoMetrics.taskListRowHorizontal)
        .frame(height: DailoMetrics.taskListRowHeight)
        .background(
            Color.dailoCard,
            in: RoundedRectangle(cornerRadius: DailoMetrics.taskCardCorner, style: .continuous)
        )
        .dailoCardShadow()
        .contentShape(Rectangle())
        .accessibilityIdentifier(DailoAccessibilityID.tasksRow(task.title))
    }
}
