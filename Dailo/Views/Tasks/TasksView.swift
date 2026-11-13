import SwiftUI

struct TasksView: View {
    enum Filter: String, CaseIterable {
        case all = "全部"
        case active = "进行中"
        case archived = "已归档"
    }

    @EnvironmentObject private var store: Store
    @State private var filter = Filter.all
    @State private var pendingDeletion: ReminderTask?
    @State private var errorMessage: String?
    let onAdd: () -> Void
    let onEdit: (UUID) -> Void

    private var tasks: [ReminderTask] {
        store.data.tasks.filter { task in
            switch filter {
            case .all: true
            case .active: !task.isArchived
            case .archived: task.isArchived
            }
        }.sorted { ($0.sortIndex, $0.title) < ($1.sortIndex, $1.title) }
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            filters
            if tasks.isEmpty {
                emptyState
                Spacer(minLength: 0)
            } else {
                taskList
            }
        }
        .padding(.horizontal, DailoMetrics.pageHorizontal)
        .padding(.top, DailoMetrics.pageTop)
        .confirmationDialog("确定删除这个事项？", isPresented: deletionBinding) {
            Button("删除", role: .destructive, action: deletePendingTask)
            Button("取消", role: .cancel) { pendingDeletion = nil }
        } message: {
            Text("相关打卡记录也会一并删除。")
        }
        .alert("操作失败", isPresented: errorBinding) {
            Button("好", role: .cancel) {}
        } message: {
            Text(errorMessage ?? "请稍后重试")
        }
    }

    private var header: some View {
        HStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: 0) {
                Text("\(store.data.tasks.filter { !$0.isArchived }.count) 个进行中")
                    .font(DailoFont.eyebrow)
                    .foregroundStyle(Color.dailoMuted)
                Text("事项")
                    .font(DailoFont.pageTitle)
                    .tracking(DailoFont.pageTitleTracking)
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
            .accessibilityIdentifier(DailoAccessibilityID.tasksAdd)
            .padding(.bottom, DailoMetrics.plusBottom)
        }
        .frame(maxWidth: .infinity)
    }

    private var filters: some View {
        HStack(spacing: DailoMetrics.filterGap) {
            ForEach(Filter.allCases, id: \.rawValue) { option in
                Button(option.rawValue) { filter = option }
                    .font(DailoFont.filter)
                    .foregroundStyle(filter == option ? Color.white : Color.dailoMuted)
                    .padding(.horizontal, DailoMetrics.filterHorizontal)
                    .padding(.vertical, DailoMetrics.filterVertical)
                    .background(filter == option ? Color.dailoInk : Color.dailoCard, in: Capsule())
                    .buttonStyle(.plain)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, DailoMetrics.filterTop)
    }

    private var taskList: some View {
        List {
            ForEach(tasks) { task in
                TaskListRow(task: task)
                    .onTapGesture { onEdit(task.id) }
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        Button("删除", role: .destructive) { pendingDeletion = task }
                        Button(task.isArchived ? "恢复" : "归档") { setArchived(!task.isArchived, task: task) }
                            .tint(.dailoInk)
                    }
                    .listRowInsets(EdgeInsets())
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
            }
            Text("左滑可归档或删除")
                .font(DailoFont.taskHint)
                .foregroundStyle(Color.dailoFaint)
                .frame(maxWidth: .infinity)
                .listRowInsets(EdgeInsets(top: DailoMetrics.taskHintTop, leading: 0, bottom: 0, trailing: 0))
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
        }
        .listStyle(.plain)
        .listRowSpacing(DailoMetrics.taskListGap)
        .contentMargins(.top, DailoMetrics.taskListTop, for: .scrollContent)
        .contentMargins(.bottom, DailoMetrics.bottomContentInset, for: .scrollContent)
        .scrollContentBackground(.hidden)
        .accessibilityIdentifier(DailoAccessibilityID.tasksList)
    }

    private var emptyState: some View {
        VStack(spacing: DailoMetrics.emptySpacing) {
            Image(systemName: "checklist")
                .font(.system(size: DailoMetrics.emptyIconSymbolSize))
                .frame(width: DailoMetrics.emptyIconSize, height: DailoMetrics.emptyIconSize)
                .background(Color.dailoMint, in: RoundedRectangle(cornerRadius: DailoMetrics.iconCorner))
            Text(filter == .archived ? "还没有归档事项" : "还没有事项")
                .font(DailoFont.emptyTitle)
            if filter != .archived {
                Button("新建事项", action: onAdd)
                    .font(DailoFont.editorAction)
                    .foregroundStyle(Color.white)
                    .padding(.horizontal, DailoMetrics.emptyCardPadding)
                    .frame(height: DailoMetrics.emptyButtonHeight)
                    .background(Color.dailoInk, in: Capsule())
                    .buttonStyle(.plain)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(DailoMetrics.emptyCardPadding)
        .background(Color.dailoCard, in: RoundedRectangle(cornerRadius: DailoMetrics.emptyCardCorner))
        .dailoCardShadow()
        .padding(.top, DailoMetrics.taskEmptyTop)
    }

    private var deletionBinding: Binding<Bool> {
        Binding(get: { pendingDeletion != nil }, set: { if !$0 { pendingDeletion = nil } })
    }

    private var errorBinding: Binding<Bool> {
        Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })
    }

    private func setArchived(_ archived: Bool, task: ReminderTask) {
        var updated = task
        updated.isArchived = archived
        do { try store.upsertTask(updated) } catch { errorMessage = error.localizedDescription }
    }

    private func deletePendingTask() {
        guard let pendingDeletion else { return }
        do {
            try store.deleteTask(id: pendingDeletion.id)
            self.pendingDeletion = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
