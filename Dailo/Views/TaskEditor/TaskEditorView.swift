import SwiftUI

struct TaskEditorView: View {
    @EnvironmentObject private var store: Store
    @Environment(\.dismiss) private var dismiss
    @State private var state: TaskEditorState
    @State private var timeSelection: TaskEditorTimeSelection?
    @State private var confirmsDeletion = false
    @State private var errorMessage: String?

    let task: ReminderTask?
    private let calendar: Calendar

    init(task: ReminderTask?, now: Date, calendar: Calendar = .current) {
        self.task = task
        self.calendar = calendar
        _state = State(initialValue: TaskEditorState(task: task, now: now, calendar: calendar))
    }

    var body: some View {
        ZStack {
            DailoBackground()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    TaskEditorHeader(
                        title: task == nil ? "新建事项" : "编辑事项",
                        canSave: state.isValid,
                        onCancel: { dismiss() },
                        onSave: save
                    )
                    TaskEditorNameSection(title: $state.title)
                    TaskEditorAppearanceSection(iconName: $state.iconName, color: $state.color)
                    TaskEditorRepeatSection(state: $state, calendar: calendar)
                    TaskEditorTimeSection(
                        slots: state.slots,
                        onEdit: showPicker,
                        onDelete: { state.removeTime(slotID: $0) },
                        onAdd: showNewTimePicker
                    )
                    primarySaveButton
                    if task != nil { deleteButton }
                }
                .padding(.horizontal, DailoMetrics.editorPageHorizontal)
                .padding(.top, DailoMetrics.editorTopPadding)
                .padding(.bottom, DailoMetrics.editorBottomPadding)
            }
        }
        .sheet(item: $timeSelection) { selection in
            TaskEditorTimePicker(initialDate: selection.initialDate) { date in
                let components = calendar.dateComponents([.hour, .minute], from: date)
                state.setTime(
                    slotID: selection.slotID,
                    hour: components.hour ?? 9,
                    minute: components.minute ?? 0
                )
            }
        }
        .confirmationDialog("确定删除这个事项？", isPresented: $confirmsDeletion, titleVisibility: .visible) {
            Button("删除", role: .destructive, action: deleteTask)
            Button("取消", role: .cancel) {}
        } message: {
            Text("相关打卡记录也会一并删除，此操作无法撤销。")
        }
        .alert("操作失败", isPresented: errorBinding) {
            Button("好", role: .cancel) {}
        } message: {
            Text(errorMessage ?? "请稍后重试")
        }
    }

    private var primarySaveButton: some View {
        Button(action: save) {
            Text("保存")
                .font(DailoFont.primaryButton)
                .foregroundStyle(Color.white)
                .frame(maxWidth: .infinity)
                .frame(height: DailoMetrics.editorSaveHeight)
                .background(Color.dailoInk, in: Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(DailoAccessibilityID.editorSave)
        .disabled(!state.isValid)
        .opacity(state.isValid ? 1 : DailoMetrics.editorDisabledOpacity)
        .padding(.top, DailoMetrics.editorSaveTop)
    }

    private var deleteButton: some View {
        Button("删除事项", role: .destructive) {
            confirmsDeletion = true
        }
        .font(DailoFont.editorAction)
        .foregroundStyle(Color.dailoDanger)
        .accessibilityIdentifier(DailoAccessibilityID.editorDelete)
        .padding(.top, DailoMetrics.editorDeleteTop)
    }

    private var errorBinding: Binding<Bool> {
        Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )
    }

    private func save() {
        let nextIndex = (store.data.tasks.map(\.sortIndex).max() ?? -1) + 1
        guard let result = state.makeTask(
            existing: task,
            sortIndex: nextIndex,
            now: store.now
        ) else { return }
        do {
            try store.upsertTask(result)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func deleteTask() {
        guard let task else { return }
        do {
            try store.deleteTask(id: task.id)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func showPicker(_ slot: TimeSlot) {
        timeSelection = TaskEditorTimeSelection(
            slotID: slot.id,
            initialDate: date(hour: slot.hour, minute: slot.minute)
        )
    }

    private func showNewTimePicker() {
        timeSelection = TaskEditorTimeSelection(slotID: nil, initialDate: date(hour: 9, minute: 0))
    }

    private func date(hour: Int, minute: Int) -> Date {
        calendar.date(
            from: DateComponents(year: 2001, month: 1, day: 1, hour: hour, minute: minute)
        ) ?? store.now
    }
}
