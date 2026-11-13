import SwiftUI

struct TodayTaskRow: View {
    let occurrence: TodayOccurrence
    let onStatusTap: () -> Void
    let onSkipToggle: () -> Void
    let onEdit: () -> Void
    let onDelete: () -> Void

    var body: some View {
        HStack(spacing: DailoMetrics.rowGap) {
            Text(occurrence.slot.formattedTime)
                .font(DailoFont.time)
                .foregroundStyle(timeColor)
                .monospacedDigit()
                .frame(width: DailoMetrics.timeWidth, alignment: .leading)
            taskIcon
            VStack(alignment: .leading, spacing: DailoMetrics.detailTop) {
                Text(occurrence.task.title)
                    .font(DailoFont.cardTitle)
                    .tracking(DailoFont.cardTitleTracking)
                    .foregroundStyle(isDeemphasized ? Color.dailoMuted : Color.dailoInk)
                    .lineLimit(1)
                detail
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            statusControl
        }
        .padding(.horizontal, DailoMetrics.rowHorizontal)
        .frame(height: DailoMetrics.rowHeight)
        .background(rowBackground)
        .contentShape(Rectangle())
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(DailoAccessibilityID.todayRow(occurrence.task.title))
        .contextMenu {
            Button("编辑", systemImage: "pencil", action: onEdit)
            Button(
                occurrence.state == .skipped ? "取消跳过" : "今天跳过",
                systemImage: occurrence.state == .skipped ? "arrow.uturn.backward" : "forward",
                action: onSkipToggle
            )
            Button("删除", systemImage: "trash", role: .destructive, action: onDelete)
        }
    }

    private var taskIcon: some View {
        Image(systemName: occurrence.task.iconName)
            .font(.system(size: DailoMetrics.symbolSize, weight: .regular))
            .foregroundStyle(Color.dailoInk)
            .frame(width: DailoMetrics.iconSize, height: DailoMetrics.iconSize)
            .background(
                occurrence.task.colorName.color,
                in: RoundedRectangle(cornerRadius: DailoMetrics.iconCorner, style: .continuous)
            )
            .saturation(isDeemphasized ? DailoMetrics.doneIconOpacity : 1)
            .opacity(isDeemphasized ? DailoMetrics.doneIconOpacity : 1)
    }

    private var detail: some View {
        HStack(spacing: DailoMetrics.detailGap) {
            Text(occurrence.task.repeat.displayName)
            if let suffix = stateSuffix {
                Circle()
                    .fill(Color.dailoFaint)
                    .frame(width: DailoMetrics.dotSize, height: DailoMetrics.dotSize)
                Text(suffix)
            }
        }
        .font(DailoFont.secondary)
        .foregroundStyle(Color.dailoMuted)
        .lineLimit(1)
    }

    @ViewBuilder
    private var statusControl: some View {
        if occurrence.state == .skipped {
            Text("已跳过")
                .font(DailoFont.badge)
                .foregroundStyle(Color.dailoFaint)
        } else {
            Button(action: onStatusTap) { activeStatusControl }
                .buttonStyle(.plain)
                .accessibilityIdentifier(DailoAccessibilityID.todayStatus(occurrence.task.title))
                .accessibilityLabel(statusAccessibilityLabel)
        }
    }

    @ViewBuilder
    private var activeStatusControl: some View {
        switch occurrence.state {
        case .done:
            Image(systemName: "checkmark")
                .font(.system(size: DailoMetrics.checkSize, weight: .bold))
                .foregroundStyle(Color.white)
                .frame(width: DailoMetrics.statusSize, height: DailoMetrics.statusSize)
                .background(Color.dailoInk, in: Circle())
        case .missed:
            Text("补勾")
                .font(DailoFont.badge)
                .foregroundStyle(Color.dailoInk)
                .padding(.horizontal, DailoMetrics.badgeHorizontal)
                .padding(.vertical, DailoMetrics.badgeVertical)
                .background(Color.dailoPeach, in: Capsule())
        case .next, .pending:
            Circle()
                .stroke(Color.dailoLine2, lineWidth: DailoMetrics.statusStroke)
                .frame(width: DailoMetrics.statusSize, height: DailoMetrics.statusSize)
        case .skipped:
            EmptyView()
        }
    }

    private var rowBackground: some View {
        RoundedRectangle(cornerRadius: DailoMetrics.nextCorner, style: .continuous)
            .fill(
                LinearGradient(
                    colors: occurrence.state == .next
                        ? [Color.dailoSky.opacity(DailoMetrics.nextOpacity), Color.dailoSky.opacity(0)]
                        : [Color.clear, Color.clear],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
    }

    private var timeColor: Color { isDeemphasized ? .dailoFaint : .dailoMuted }
    private var isDeemphasized: Bool { occurrence.state == .done || occurrence.state == .skipped }

    private var statusAccessibilityLabel: String {
        let prefix = occurrence.state == .done ? "取消打卡" : "打卡"
        return "\(prefix)：\(occurrence.task.title) \(occurrence.slot.formattedTime)"
    }

    private var stateSuffix: String? {
        switch occurrence.state {
        case .done, .pending: nil
        case .missed: "已错过"
        case .next: "下一件"
        case .skipped: "已跳过"
        }
    }
}
