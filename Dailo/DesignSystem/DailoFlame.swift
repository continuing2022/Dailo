import CoreText
import SwiftUI
import UIKit

struct DailoFlame: View {
    let size: CGFloat

    var body: some View {
        Group {
            if Self.hasEmojiFont {
                EmojiFlameLabel(size: size)
            } else {
                Image(systemName: "flame.fill")
                    .font(.system(size: size, weight: .semibold))
                    .foregroundStyle(Color.dailoPeach)
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }

    private static var hasEmojiFont: Bool {
        guard UIFont(name: "AppleColorEmoji", size: DailoMetrics.heroFlameSize) != nil else {
            return false
        }
        let value = "🔥"
        let requested = CTFontCreateWithName(
            "AppleColorEmoji" as CFString,
            DailoMetrics.heroFlameSize,
            nil
        )
        let resolved = CTFontCreateForString(
            requested,
            value as CFString,
            CFRange(location: 0, length: value.utf16.count)
        )
        guard (CTFontCopyPostScriptName(resolved) as String).contains("ColorEmoji"),
              let fontURL = CTFontCopyAttribute(resolved, kCTFontURLAttribute) as? URL else {
            return false
        }
        return FileManager.default.fileExists(atPath: fontURL.path)
    }
}

private struct EmojiFlameLabel: UIViewRepresentable {
    let size: CGFloat

    func makeUIView(context: Context) -> UILabel {
        let label = UILabel()
        label.text = "🔥"
        label.font = UIFont(name: "AppleColorEmoji", size: size)
        label.textAlignment = .center
        return label
    }

    func updateUIView(_ uiView: UILabel, context: Context) {
        uiView.font = UIFont(name: "AppleColorEmoji", size: size)
    }
}
