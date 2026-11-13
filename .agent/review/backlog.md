# 待办 backlog（lead 走查发现，尚未派单）

按发现时间排序，`目标里程碑` 指计划塞进哪一轮任务书。

| # | 级别 | 位置 | 问题 | 目标 |
| --- | --- | --- | --- | --- |
| B1 | P2 | `Dailo/Store/Store.swift:148-156` | `deleteTask(id:)` 不做 `originalData` 回滚，`save()` 抛错时内存数据已删、磁盘未删（`upsertTask` 有回滚）。归档路径同理需检查 | M4 |
| B2 | P2 | `Dailo/Store/Store.swift:158-170` | `save()` 里顺手做 `StreakRecorder.observe` 写 `data.stats`——持久化函数带副作用；且保存失败时内存里的 bestStreak 已变 | M4 |
| B3 | P2 | 全局 | 跨 04:00 日界时无时钟驱动：`store.now` 是计算属性但无 timer/significantTimeChange，App 挂夜里不重算，Hero 的「还有 N 分钟」也会停住。建议 `Timer.publish(every: 60)` + `scenePhase == .active` 时 bump `clockTick` | M4 |
| B4 | P2 | `Dailo/Models/ReminderTask.swift` + `StreakCalculator.swift:105-106/119` | 归档任务后其历史日变 `.neutral`，可能把原本不连续的两段连起来（跨过断点），使保存的 `bestStreak` 偏高。建议归档任务的**历史**仍按 incomplete 判定，只有当前以后的日期才 neutral | M4 评估 |
| B5 | P3 | `DailoTests/*` | 大量用例只有 1 条断言（多为关键值断言，可接受）；`NotificationPlannerTests` 7 个用例各 1 条断言，缺"预算截断后仍严格升序"这类组合断言 | M4 |
| B6 | P2 | `Dailo/Store/Store.swift:158-170` vs `Dailo/WidgetShared/WidgetActionService.swift:12` | 小组件写入用 `NSFileCoordinator`，App 的 `save()` 是裸 `.atomic` 写，两者并发时可能丢更新（App 覆盖掉小组件的打卡）。建议 App 侧 `save()` 也走 `NSFileCoordinator(writingItemAt:options:.forMerging)`；`scenePhase == .active` 已有 `reloadIfChangedExternally()`（`DailoApp.swift:94`），行为对但写入端不对称 | M4 |
