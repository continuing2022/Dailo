import SwiftUI

struct TodaySections: View {
    let sections: [TodaySection]
    let onStatusTap: (TodayOccurrence) -> Void
    let onSkipToggle: (ReminderTask) -> Void
    let onEdit: (UUID) -> Void
    let onDelete: (ReminderTask) -> Void

    var body: some View {
        VStack(spacing: DailoMetrics.moduleSpacing) {
            ForEach(sections) { section in
                VStack(spacing: 0) {
                    HStack {
                        Text(section.period.title)
                            .font(DailoFont.sectionTitle)
                            .foregroundStyle(Color.dailoMuted)
                        Spacer()
                        Text("\(section.handledCount) / \(section.countedRows.count)")
                            .font(DailoFont.sectionCount)
                            .foregroundStyle(Color.dailoFaint)
                            .monospacedDigit()
                    }
                    .padding(.horizontal, DailoMetrics.sectionHeaderHorizontal)
                    .padding(.bottom, DailoMetrics.sectionHeaderBottom)

                    VStack(spacing: 0) {
                        ForEach(Array(section.rows.enumerated()), id: \.element.id) { index, row in
                            if index > 0 {
                                Rectangle()
                                    .fill(Color.dailoLine)
                                    .frame(height: DailoMetrics.separatorHeight)
                            }
                            TodayTaskRow(
                                occurrence: row,
                                onStatusTap: { onStatusTap(row) },
                                onSkipToggle: { onSkipToggle(row.task) },
                                onEdit: { onEdit(row.task.id) },
                                onDelete: { onDelete(row.task) }
                            )
                        }
                    }
                    .padding(.horizontal, DailoMetrics.groupHorizontal)
                    .padding(.vertical, DailoMetrics.groupVertical)
                    .background(Color.dailoCard, in: RoundedRectangle(cornerRadius: DailoMetrics.groupCorner, style: .continuous))
                    .dailoCardShadow()
                }
            }
        }
        .padding(.top, DailoMetrics.moduleSpacing)
    }
}
