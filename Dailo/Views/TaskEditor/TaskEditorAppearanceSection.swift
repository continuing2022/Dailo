import SwiftUI

struct TaskEditorAppearanceSection: View {
    @Binding var iconName: String
    @Binding var color: DailoTaskColor

    private var columns: [GridItem] {
        Array(
            repeating: GridItem(.flexible(), spacing: DailoMetrics.editorIconSpacing),
            count: DailoMetrics.editorIconColumns
        )
    }

    var body: some View {
        TaskEditorSection(title: "图标与颜色") {
            TaskEditorCard {
                VStack(alignment: .leading, spacing: 0) {
                    LazyVGrid(columns: columns, spacing: DailoMetrics.editorIconSpacing) {
                        ForEach(DailoTaskCatalog.iconNames, id: \.self) { name in
                            iconButton(name)
                        }
                    }
                    HStack(spacing: DailoMetrics.editorColorSpacing) {
                        ForEach(DailoTaskCatalog.colors, id: \.self) { taskColor in
                            colorButton(taskColor)
                        }
                    }
                    .padding(.top, DailoMetrics.editorColorTop)
                }
                .padding(DailoMetrics.editorCardPadding)
            }
        }
    }

    private func iconButton(_ name: String) -> some View {
        let isSelected = iconName == name
        return Button {
            iconName = name
        } label: {
            Image(systemName: name)
                .font(.system(size: DailoMetrics.editorIconSymbolSize, weight: .regular))
                .foregroundStyle(Color.dailoInk)
                .frame(width: DailoMetrics.editorIconSize, height: DailoMetrics.editorIconSize)
                .background(
                    isSelected
                        ? color.color
                        : Color.dailoBg,
                    in: RoundedRectangle(cornerRadius: DailoMetrics.editorIconCorner, style: .continuous)
                )
                .overlay {
                    RoundedRectangle(cornerRadius: DailoMetrics.editorIconCorner, style: .continuous)
                        .stroke(
                            isSelected ? Color.dailoInk : Color.clear,
                            lineWidth: DailoMetrics.editorSelectionStroke
                        )
                }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("选择图标")
        .accessibilityValue(isSelected ? "已选择" : "未选择")
    }

    private func colorButton(_ taskColor: DailoTaskColor) -> some View {
        let isSelected = color == taskColor
        return Button {
            color = taskColor
        } label: {
            ZStack {
                if isSelected {
                    Circle()
                        .fill(Color.dailoInk)
                        .frame(
                            width: DailoMetrics.editorColorSelectionSize,
                            height: DailoMetrics.editorColorSelectionSize
                        )
                    Circle()
                        .fill(Color.dailoCard)
                        .frame(width: DailoMetrics.editorColorWhiteRing, height: DailoMetrics.editorColorWhiteRing)
                }
                Circle()
                    .fill(taskColor.color)
                    .frame(width: DailoMetrics.editorColorSize, height: DailoMetrics.editorColorSize)
            }
            .frame(
                width: DailoMetrics.editorColorSelectionSize,
                height: DailoMetrics.editorColorSelectionSize
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel("选择\(taskColor.rawValue)颜色")
        .accessibilityValue(isSelected ? "已选择" : "未选择")
    }
}
