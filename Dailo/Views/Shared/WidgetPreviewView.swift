import SwiftUI

enum WidgetPreviewSize: String, Sendable {
    case small
    case medium
    case large

    var frame: CGSize {
        switch self {
        case .small:
            CGSize(width: 158, height: 158)
        case .medium:
            CGSize(width: 338, height: 158)
        case .large:
            CGSize(width: 338, height: 354)
        }
    }
}

struct WidgetPreviewView: View {
    @EnvironmentObject private var store: Store
    let size: WidgetPreviewSize

    private var snapshot: WidgetSnapshot {
        WidgetSnapshotBuilder.build(data: store.data, now: store.now)
    }

    var body: some View {
        ZStack(alignment: .top) {
            DailoBackground()
            widget
                .frame(width: size.frame.width, height: size.frame.height)
                .background(Color.dailoCard.opacity(DailoMetrics.widgetBackgroundOpacity))
                .clipShape(
                    RoundedRectangle(
                        cornerRadius: DailoMetrics.widgetCorner,
                        style: .continuous
                    )
                )
                .dailoCardShadow()
                .padding(.top, DailoMetrics.widgetPreviewTop)
        }
    }

    @ViewBuilder
    private var widget: some View {
        switch size {
        case .small:
            SmallWidgetView(snapshot: snapshot)
        case .medium:
            MediumWidgetView(snapshot: snapshot)
        case .large:
            LargeWidgetView(snapshot: snapshot)
        }
    }
}
