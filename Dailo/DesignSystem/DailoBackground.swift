import SwiftUI

struct DailoBackground: View {
    var body: some View {
        GeometryReader { proxy in
            ZStack {
                Color.dailoBg
                RadialGradient(
                    colors: [.dailoBackgroundGreenGlow, .clear],
                    center: UnitPoint(x: 0.88, y: -0.08),
                    startRadius: 0,
                    endRadius: proxy.size.width * 0.85
                )
                .opacity(DailoMetrics.glowOpacity)
                RadialGradient(
                    colors: [.dailoBackgroundPeachGlow, .clear],
                    center: UnitPoint(x: -0.12, y: 0.12),
                    startRadius: 0,
                    endRadius: proxy.size.width * 0.72
                )
                .opacity(DailoMetrics.glowOpacity)
            }
        }
        .ignoresSafeArea()
    }
}

extension View {
    func dailoCardShadow() -> some View {
        shadow(
            color: Color.dailoInk.opacity(DailoMetrics.cardSmallShadowOpacity),
            radius: DailoMetrics.cardSmallShadowRadius,
            y: DailoMetrics.cardSmallShadowY
        )
        .shadow(
            color: Color.dailoInk.opacity(DailoMetrics.cardLargeShadowOpacity),
            radius: DailoMetrics.cardLargeShadowRadius,
            y: DailoMetrics.cardLargeShadowY
        )
    }
}
