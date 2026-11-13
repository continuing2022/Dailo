import Foundation

enum DailoTaskCatalog {
    static let iconNames = [
        "pill",
        "doc.text",
        "drop",
        "figure.walk",
        "dumbbell",
        "figure.flexibility",
        "book",
        "bell",
        "sun.max",
        "moon",
        "leaf",
        "target"
    ]

    static let colors = DailoTaskColor.allCases

    static var defaultIconName: String { iconNames[0] }
    static var defaultColor: DailoTaskColor { .mint }

    static func validIconName(_ name: String) -> String {
        iconNames.contains(name) ? name : defaultIconName
    }

}
