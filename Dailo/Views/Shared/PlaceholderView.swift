import SwiftUI

struct PlaceholderView: View {
    let title: String

    var body: some View {
        VStack(spacing: DailoMetrics.placeholderSpacing) {
            Text(title)
                .font(DailoFont.placeholderTitle)
                .foregroundStyle(Color.dailoInk)
            Text("M1 实现")
                .font(DailoFont.body)
                .foregroundStyle(Color.dailoMuted)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.bottom, DailoMetrics.bottomContentInset)
        .background(Color.clear)
    }
}
