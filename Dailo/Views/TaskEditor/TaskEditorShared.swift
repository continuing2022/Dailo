import SwiftUI

struct TaskEditorSection<Content: View>: View {
    let title: String
    let content: Content

    init(title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title)
                .font(DailoFont.editorSection)
                .foregroundStyle(Color.dailoMuted)
                .padding(.horizontal, DailoMetrics.editorSectionLabelHorizontal)
                .padding(.bottom, DailoMetrics.editorSectionLabelBottom)
            content
        }
        .padding(.top, DailoMetrics.editorSectionTop)
    }
}

struct TaskEditorCard<Content: View>: View {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        content
            .background(
                Color.dailoCard,
                in: RoundedRectangle(cornerRadius: DailoMetrics.editorCardCorner, style: .continuous)
            )
            .dailoCardShadow()
    }
}
