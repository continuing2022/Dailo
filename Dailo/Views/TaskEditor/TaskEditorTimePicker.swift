import SwiftUI

struct TaskEditorTimeSelection: Identifiable {
    let id = UUID()
    let slotID: UUID?
    let initialDate: Date
}

struct TaskEditorTimePicker: View {
    @Environment(\.dismiss) private var dismiss
    @State private var selection: Date
    let onSave: (Date) -> Void

    init(initialDate: Date, onSave: @escaping (Date) -> Void) {
        _selection = State(initialValue: initialDate)
        self.onSave = onSave
    }

    var body: some View {
        NavigationStack {
            DatePicker("提醒时间", selection: $selection, displayedComponents: .hourAndMinute)
                .datePickerStyle(.wheel)
                .labelsHidden()
                .frame(height: DailoMetrics.editorTimePickerHeight)
                .tint(.dailoInk)
                .navigationTitle("提醒时间")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("取消") { dismiss() }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("添加") {
                            onSave(selection)
                            dismiss()
                        }
                    }
                }
        }
        .presentationDetents([.medium])
        .presentationDragIndicator(.visible)
    }
}
