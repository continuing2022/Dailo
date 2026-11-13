import SwiftUI

struct TaskEditorRepeatSection: View {
    @Binding var state: TaskEditorState
    let calendar: Calendar

    var body: some View {
        TaskEditorSection(title: "重复") {
            TaskEditorCard {
                VStack(spacing: 0) {
                    HStack(spacing: DailoMetrics.editorSegmentGap) {
                        ForEach(TaskRepeatKind.allCases, id: \.rawValue) { kind in
                            segment(kind)
                        }
                    }
                    if state.repeatKind == .custom {
                        weekdayPicker
                            .padding(.top, DailoMetrics.editorWeekdayTop)
                            .transition(.opacity)
                    }
                    if state.repeatKind == .once {
                        datePicker
                            .padding(.top, DailoMetrics.editorDateTop)
                            .transition(.opacity)
                    }
                }
                .padding(DailoMetrics.editorCardPadding)
                .animation(
                    .easeInOut(duration: DailoMetrics.tabTransitionDuration),
                    value: state.repeatKind
                )
            }
        }
    }

    private func segment(_ kind: TaskRepeatKind) -> some View {
        let isSelected = state.repeatKind == kind
        return Button {
            state.setRepeatKind(kind)
        } label: {
            Text(kind.title)
                .font(DailoFont.editorSegment)
                .foregroundStyle(isSelected ? Color.white : Color.dailoMuted)
                .frame(maxWidth: .infinity)
                .frame(height: DailoMetrics.editorSegmentHeight)
                .background(isSelected ? Color.dailoInk : Color.clear, in: Capsule())
        }
        .buttonStyle(.plain)
    }

    private var weekdayPicker: some View {
        HStack(spacing: DailoMetrics.editorWeekdayGap) {
            ForEach(Weekday.ordered, id: \.rawValue) { day in
                let isSelected = state.customDays.contains(day)
                Button {
                    if isSelected {
                        state.customDays.remove(day)
                    } else {
                        state.customDays.insert(day)
                    }
                } label: {
                    Text(day.shortChineseName)
                        .font(DailoFont.editorWeekday)
                        .foregroundStyle(isSelected ? Color.white : Color.dailoMuted)
                        .frame(width: DailoMetrics.editorWeekdaySize, height: DailoMetrics.editorWeekdaySize)
                        .background(isSelected ? Color.dailoInk : Color.dailoBg, in: Circle())
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var datePicker: some View {
        HStack {
            Text("日期")
                .font(DailoFont.body)
                .foregroundStyle(Color.dailoMuted)
            Spacer()
            DatePicker("日期", selection: onceDateBinding, displayedComponents: .date)
                .labelsHidden()
                .tint(.dailoInk)
        }
    }

    private var onceDateBinding: Binding<Date> {
        Binding(
            get: {
                calendar.date(from: state.onceDate.dateComponents(hour: 12)) ?? Date()
            },
            set: { state.onceDate = DateKey(containing: $0, calendar: calendar) }
        )
    }
}
