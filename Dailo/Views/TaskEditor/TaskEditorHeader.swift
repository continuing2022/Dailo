import SwiftUI

struct TaskEditorHeader: View {
    let title: String
    let canSave: Bool
    let onCancel: () -> Void
    let onSave: () -> Void

    var body: some View {
        ZStack {
            Text(title)
                .font(DailoFont.editorHeader)
                .foregroundStyle(Color.dailoInk)
            HStack {
                Button("取消", action: onCancel)
                    .foregroundStyle(Color.dailoMuted)
                Spacer()
                Button("保存", action: onSave)
                    .foregroundStyle(canSave ? Color.dailoInk : Color.dailoFaint)
                    .disabled(!canSave)
            }
            .font(DailoFont.editorAction)
        }
        .frame(height: DailoMetrics.editorHeaderHeight)
    }
}
