import SwiftUI

struct TodayHero: View {
    let presentation: TodayPresentation
    let streak: Int
    let now: Date

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 0) {
                    Text("今日完成度")
                        .font(DailoFont.heroLabel)
                        .foregroundStyle(Color.white.opacity(DailoMetrics.heroMutedOpacity))
                    HStack(alignment: .firstTextBaseline, spacing: DailoMetrics.heroNumberGap) {
                        completedNumber
                        Text("已完成 \(presentation.completedCount) 件")
                            .font(DailoFont.heroCompleted)
                            .foregroundStyle(Color.white.opacity(DailoMetrics.heroSecondaryOpacity))
                    }
                    .padding(.top, DailoMetrics.heroNumberTop)
                }
                Spacer()
                HStack(spacing: DailoMetrics.heroChipGap) {
                    DailoFlame(size: DailoMetrics.heroFlameSize)
                    Text("\(streak) 天")
                        .font(DailoFont.chip)
                        .foregroundStyle(Color.white)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityIdentifier(DailoAccessibilityID.heroStreak)
                .accessibilityValue("\(streak)")
                .padding(.horizontal, DailoMetrics.heroChipHorizontal)
                .padding(.vertical, DailoMetrics.heroChipVertical)
                .background(Color.white.opacity(DailoMetrics.chipOpacity), in: Capsule())
            }

            progressBar
                .padding(.top, DailoMetrics.heroBarTop)

            HStack {
                Text("下一件")
                    .font(DailoFont.secondary)
                    .foregroundStyle(Color.white.opacity(DailoMetrics.heroFractionOpacity))
                Spacer()
                nextDescription
            }
            .padding(.top, DailoMetrics.heroNextPaddingTop)
            .padding(.top, DailoMetrics.heroNextTop)
        }
        .padding(.horizontal, DailoMetrics.heroHorizontal)
        .padding(.top, DailoMetrics.heroTopPadding)
        .padding(.bottom, DailoMetrics.heroBottomPadding)
        .frame(height: DailoMetrics.heroHeight)
        .background(Color.dailoDark, in: RoundedRectangle(cornerRadius: DailoMetrics.heroCorner, style: .continuous))
        .shadow(
            color: Color.black.opacity(DailoMetrics.heroShadowOpacity),
            radius: DailoMetrics.heroShadowRadius,
            y: DailoMetrics.heroShadowY
        )
        .padding(.top, DailoMetrics.heroTop)
    }

    private var completedNumber: some View {
        HStack(alignment: .firstTextBaseline, spacing: 0) {
            Text("\(presentation.completedCount)")
                .font(DailoFont.heroNumber)
                .tracking(DailoFont.heroNumberTracking)
            Text("/\(presentation.totalCount)")
                .font(DailoFont.heroFraction)
                .foregroundStyle(Color.white.opacity(DailoMetrics.heroFractionOpacity))
        }
        .foregroundStyle(Color.white)
        .monospacedDigit()
        .accessibilityElement(children: .ignore)
        .accessibilityIdentifier(DailoAccessibilityID.heroCompleted)
        .accessibilityValue("\(presentation.completedCount)/\(presentation.totalCount)")
    }

    private var progressBar: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(DailoMetrics.heroTrackOpacity))
                Capsule()
                    .fill(Color.white)
                    .frame(width: proxy.size.width * presentation.progress)
                    .animation(.easeOut(duration: DailoMetrics.progressAnimation), value: presentation.progress)
            }
        }
        .frame(height: DailoMetrics.heroBarHeight)
    }

    @ViewBuilder
    private var nextDescription: some View {
        if let next = presentation.next {
            HStack(spacing: 0) {
                Text(next.slot.formattedTime + " " + next.task.title)
                    .font(DailoFont.heroNext)
                    .foregroundStyle(Color.white)
                Text(" · " + DailoDateFormatting.remaining(until: next.scheduledAt, from: now))
                    .font(DailoFont.secondary)
                    .foregroundStyle(Color.white.opacity(DailoMetrics.heroFractionOpacity))
            }
            .monospacedDigit()
        } else if presentation.allSkipped {
            Text("今天已全部跳过")
                .font(DailoFont.heroNext)
                .foregroundStyle(Color.white)
        } else if presentation.rows.isEmpty {
            Text("今天没有安排")
                .font(DailoFont.heroNext)
                .foregroundStyle(Color.white)
        } else {
            Text("今天已全部完成")
                .font(DailoFont.heroNext)
                .foregroundStyle(Color.white)
        }
    }
}
