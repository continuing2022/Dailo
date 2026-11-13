enum DailoAccessibilityID {
    static let heroCompleted = "hero.completed"
    static let heroStreak = "hero.streak"
    static let tasksList = "tasks.list"
    static let editorTitle = "editor.title"
    static let editorSave = "editor.save"
    static let editorDelete = "editor.delete"
    static let todayAdd = "today.add"
    static let tasksAdd = "tasks.add"

    static func todayRow(_ title: String) -> String { "today.row.\(title)" }
    static func todayStatus(_ title: String) -> String { "today.status.\(title)" }
    static func tasksRow(_ title: String) -> String { "tasks.row.\(title)" }
}
