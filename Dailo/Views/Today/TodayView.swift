import SwiftUI

struct TodayView: View {
    @EnvironmentObject private var store: Store
    @EnvironmentObject private var notificationCoordinator: NotificationCoordinator
    @State private var taskPendingDeletion: ReminderTask?
    @State private var errorMessage: String?
    let onAdd: () -> Void
    let onEdit: (UUID) -> Void

    private var presentation: TodayPresentation {
        TodayPresentationBuilder.build(data: store.data, now: store.now)
    }

    private var streak: Int {
        let throughDate = presentation.totalCount > 0
            && presentation.completedCount == presentation.totalCount
            ? presentation.dateKey
            : presentation.dateKey.advanced(by: -1)
        return StreakCalculator.globalStreak(
            tasks: store.data.tasks,
            checkIns: store.data.checkIns,
            asOf: throughDate
        )
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 0) {
                TodayHeader(
                    dateText: DailoDateFormatting.header(for: store.now),
                    remaining: presentation.remainingCount,
                    onAdd: onAdd
                )

                if notificationCoordinator.permissionState == .denied {
                    NotificationPermissionBanner()
                        .padding(.top, DailoMetrics.bannerTop)
                }

                if store.data.tasks.isEmpty {
                    TodayEmptyState(onAdd: onAdd)
                } else {
                    TodayHero(presentation: presentation, streak: streak, now: store.now)
                    TodaySections(
                        sections: presentation.sections,
                        onStatusTap: toggle,
                        onSkipToggle: toggleSkip,
                        onEdit: onEdit,
                        onDelete: { taskPendingDeletion = $0 }
                    )
                }
            }
            .padding(.horizontal, DailoMetrics.pageHorizontal)
            .padding(.top, DailoMetrics.pageTop)
            .padding(.bottom, DailoMetrics.bottomContentInset)
        }
        .background(Color.clear)
        .confirmationDialog(
            "确定删除这个事项？",
            isPresented: deletionBinding,
            titleVisibility: .visible
        ) {
            Button("删除事项", role: .destructive, action: deletePendingTask)
            Button("取消", role: .cancel) { taskPendingDeletion = nil }
        } message: {
            Text("相关打卡记录也会一并删除。")
        }
        .alert("操作失败", isPresented: errorBinding) {
            Button("好", role: .cancel) {}
        } message: {
            Text(errorMessage ?? "请稍后重试")
        }
    }

    private var deletionBinding: Binding<Bool> {
        Binding(
            get: { taskPendingDeletion != nil },
            set: { if !$0 { taskPendingDeletion = nil } }
        )
    }

    private var errorBinding: Binding<Bool> {
        Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )
    }

    private func toggle(_ occurrence: TodayOccurrence) {
        let wasComplete = presentation.totalCount > 0
            && presentation.completedCount == presentation.totalCount
        do {
            let completed = try withAnimation(
                .spring(
                    response: DailoMetrics.checkAnimationResponse,
                    dampingFraction: DailoMetrics.checkAnimationDamping
                )
            ) {
                try store.toggleCheckIn(
                    taskID: occurrence.task.id,
                    slotID: occurrence.slot.id,
                    dateKey: presentation.dateKey,
                    completedAt: store.now,
                    source: .app
                )
            }
            let updated = TodayPresentationBuilder.build(data: store.data, now: store.now)
            if completed && !wasComplete && updated.completedCount == updated.totalCount {
                DailoHaptics.success()
            } else {
                DailoHaptics.selection()
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func deletePendingTask() {
        guard let task = taskPendingDeletion else { return }
        do {
            try store.deleteTask(id: task.id)
            taskPendingDeletion = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func toggleSkip(_ task: ReminderTask) {
        var updated = task
        if updated.skips.contains(presentation.dateKey) {
            updated.skips.remove(presentation.dateKey)
        } else {
            updated.skips.insert(presentation.dateKey)
        }
        do {
            try store.upsertTask(updated)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

private struct TodayHeader: View {
    let dateText: String
    let remaining: Int
    let onAdd: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(dateText)
                        .font(DailoFont.eyebrow)
                        .foregroundStyle(Color.dailoMuted)
                    Text("今天")
                        .font(DailoFont.pageTitle)
                        .tracking(DailoFont.pageTitleTracking)
                        .foregroundStyle(Color.dailoInk)
                        .padding(.top, DailoMetrics.headerTitleTop)
                }
                Spacer()
                Button(action: onAdd) {
                    Image(systemName: "plus")
                        .font(.system(size: DailoMetrics.plusSymbolSize, weight: .regular))
                        .foregroundStyle(Color.white)
                        .frame(width: DailoMetrics.plusButtonSize, height: DailoMetrics.plusButtonSize)
                        .background(Color.dailoInk, in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier(DailoAccessibilityID.todayAdd)
                .accessibilityLabel("添加事项")
                .padding(.bottom, DailoMetrics.plusBottom)
            }
            Text("还有 \(remaining) 件要做")
                .font(DailoFont.subtitle)
                .foregroundStyle(Color.dailoMuted)
                .padding(.top, DailoMetrics.subtitleTop)
        }
    }
}

private struct TodayEmptyState: View {
    let onAdd: () -> Void

    var body: some View {
        VStack(spacing: DailoMetrics.emptySpacing) {
            Image(systemName: "checklist")
                .font(.system(size: DailoMetrics.emptyIconSymbolSize, weight: .regular))
                .foregroundStyle(Color.dailoInk)
                .frame(width: DailoMetrics.emptyIconSize, height: DailoMetrics.emptyIconSize)
                .background(Color.dailoMint, in: RoundedRectangle(cornerRadius: DailoMetrics.iconCorner))
            Text("今天还没有事项")
                .font(DailoFont.emptyTitle)
                .foregroundStyle(Color.dailoInk)
            Text("从一件小事开始，设置你的第一个提醒")
                .font(DailoFont.secondary)
                .foregroundStyle(Color.dailoMuted)
            Button(action: onAdd) {
                Text("新建第一个事项")
                    .font(DailoFont.editorAction)
                    .foregroundStyle(Color.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: DailoMetrics.emptyButtonHeight)
                    .background(Color.dailoInk, in: Capsule())
            }
            .buttonStyle(.plain)
            .padding(.top, DailoMetrics.emptyButtonTop)
        }
        .frame(maxWidth: .infinity)
        .padding(DailoMetrics.emptyCardPadding)
        .background(
            Color.dailoCard,
            in: RoundedRectangle(cornerRadius: DailoMetrics.emptyCardCorner, style: .continuous)
        )
        .dailoCardShadow()
        .padding(.top, DailoMetrics.emptyCardTop)
    }
}
