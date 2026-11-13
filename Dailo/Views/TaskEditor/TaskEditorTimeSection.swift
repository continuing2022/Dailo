import SwiftUI

struct TaskEditorTimeSection: View {
    let slots: [TimeSlot]
    let onEdit: (TimeSlot) -> Void
    let onDelete: (UUID) -> Void
    let onAdd: () -> Void

    var body: some View {
        TaskEditorSection(title: "提醒时间") {
            TaskEditorCard {
                VStack(spacing: 0) {
                    ForEach(Array(slots.sorted().enumerated()), id: \.element.id) { index, slot in
                        if index > 0 {
                            Rectangle()
                                .fill(Color.dailoLine)
                                .frame(height: DailoMetrics.separatorHeight)
                                .padding(.horizontal, DailoMetrics.editorTimeHorizontal)
                        }
                        timeRow(slot)
                    }
                    Rectangle()
                        .fill(Color.dailoLine)
                        .frame(height: DailoMetrics.separatorHeight)
                        .padding(.horizontal, DailoMetrics.editorTimeHorizontal)
                    Button(action: onAdd) {
                        HStack {
                            Image(systemName: "plus")
                            Text("添加时间点")
                            Spacer()
                        }
                        .font(DailoFont.editorAddTime)
                        .foregroundStyle(Color.dailoInk)
                        .padding(.horizontal, DailoMetrics.editorTimeHorizontal)
                        .frame(height: DailoMetrics.editorAddHeight)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func timeRow(_ slot: TimeSlot) -> some View {
        HStack {
            Button {
                onEdit(slot)
            } label: {
                Text(slot.formattedTime)
                    .font(DailoFont.editorTime)
                    .foregroundStyle(Color.dailoInk)
                    .monospacedDigit()
            }
            .buttonStyle(.plain)
            Spacer()
            Button {
                onDelete(slot.id)
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: DailoMetrics.editorDeleteSymbolSize, weight: .semibold))
                    .foregroundStyle(Color.dailoFaint)
                    .frame(width: DailoMetrics.editorDeleteSize, height: DailoMetrics.editorDeleteSize)
                    .background(Color.dailoBg, in: Circle())
            }
            .buttonStyle(.plain)
            .disabled(slots.count <= 1)
            .opacity(slots.count <= 1 ? DailoMetrics.editorDisabledOpacity : 1)
            .accessibilityLabel("删除 \(slot.formattedTime)")
        }
        .padding(.horizontal, DailoMetrics.editorTimeHorizontal)
        .frame(height: DailoMetrics.editorTimeRowHeight)
    }
}
