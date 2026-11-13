import SwiftUI

struct TaskEditorNameSection: View {
    @Binding var title: String

    var body: some View {
        TaskEditorSection(title: "名称") {
            TaskEditorCard {
                TextField("事项名称", text: $title)
                    .accessibilityIdentifier(DailoAccessibilityID.editorTitle)
                    .font(DailoFont.editorName)
                    .foregroundStyle(Color.dailoInk)
                    .padding(.horizontal, DailoMetrics.editorNameHorizontal)
                    .frame(height: DailoMetrics.editorNameHeight)
            }
        }
    }
}
