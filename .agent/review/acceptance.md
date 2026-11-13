# §14 验收清单对照表

状态：`未开始` / `代码已就绪` / `已验通过` / `模拟器无法验`
证据列写「谁跑的 + 命令/文件 + 关键数字」。

| # | 验收项（docs/设计文档.md §14） | 里程碑 | 状态 | 证据 |
| --- | --- | --- | --- | --- |
| 1 | 新建一条事项 ≤15 秒（点几下能完成） | M1a | 已验通过 | lead：`--open-sheet=new` 截图 + 无障碍树实测路径 = 点「+」→ 名称输入 → 「保存」共 3 次点击 + 1 段文字输入；XCUITest `testCreateTaskAppearsInList` 覆盖同一路径（M2 修 W1 后转绿） |
| 2 | 20 条事项 × 5 时间点 → pending ≤ 60 | M1b | 已验通过 | lead：`verify-notifications.sh 20x5` → **60 条**、严格升序、id 唯一、跨度 89.5h（M1b 时 92.5h），20×5=100 候选被预算截断 |
| 3 | 删除/归档事项后对应 pending 被清掉 | M1b | 已验通过 | lead：`bash .agent/scripts/verify-delete-clears-notifications.sh`（App 自带 `--verify-notification-removal` 钩子，20×5 压测数据）→ before=57，删一条后该事项 2→0、总数 58，归档后 2→0、总数 59，清空后 0；证据 `.agent/shots/notification-acceptance.json` |
| 4 | 跨 04:00 日界正确（03:59 归前一天） | M0/M2 | 已验通过 | `DailoTests/DateKeyTests`：`testBeforeFourBelongsToPreviousDay`、`testFourBelongsToCurrentDay`、跨月/跨年/闰年；M4 补「挂过夜 tick 后 UI 换天」（B3） |
| 5 | 连续三天全勾 → 3；第四天跳过 → 仍 3 | M2 | 已验通过 | `DailoTests/StreakCalculatorTests`：`testCompletedSkipCompletedProducesFourDayGlobalStreak`、`testAllTasksSkippedIsNeutral`、`testDayWithoutAnyScheduleIsNeutral`、`testPartialTaskOnFourthDayResetsGlobalStreak`；`DailoTests` 56 用例全绿 |
| 6 | 通知「完成」按钮只勾当前时间点 | M1b | 已验通过 | `NotificationActionTests`；`ReminderNotificationInfo` 解析 `taskID/slotID/dateKey` → `makeCheckIn(source: .notification)` 为 slot 级；`NotificationPlannerTests.testNotificationCompletionSuppressesRemainingTaskSlotsForDate` 验证只影响该任务当日剩余 |
| 7 | 导出 JSON 能导入还原（round-trip） | M4 | 已验通过 | `DailoTests/BackupSettingsTests.testExportImportRoundTripRestoresTasksCheckInsStatsAndSnapshot`：导出→导入后 tasks/checkIns/stats/snapshot 全等；`testImportRejectsUnsupportedSchemaAndInvalidSlots` 拒绝坏数据；78 用例全绿；入口见 `.agent/shots/settings.png`「导出 JSON / 导入备份」 |
| 8 | 小组件三尺寸视觉正确 | M3 | 已验通过 | lead：`--widget-preview` 截图量测卡片 **337×353 / 337×157 / 157×157 pt**（规格 338×354 / 338×158 / 158×158）；三尺寸内容与 §7 表格一致；`.appex` 已嵌入 `Dailo.app/PlugIns`，bundle 为 `com.dailo.app.widgets`、extension point 为 `com.apple.widgetkit-extension`；大组件日期 `11月13日 周五`（W7 已修，`Dailo/WidgetShared/WidgetSnapshot.swift:92-95`） |
| 9 | 点圆打卡后 App 数字同步 | M3 | 模拟器无法验（代码+单测就绪） | `WidgetActionService.checkIn` 用 `NSFileCoordinator` 协调写 store.json + snapshot（`source: .widget`）；App 侧 `reloadIfChangedExternally()`（`DailoApp.swift:94`，`scenePhase == .active`）按 mtime/version 重载；单测覆盖；真机桌面点圆交互待真机 |
| 10 | 免费签名 7 天限制写进 README | M4 | 已验通过 | `README.md:29-38`「真机安装与每 7 天重签」：两个 target 都要选个人 Team、App Group `group.com.dailo.app`、原位覆盖安装、先导出备份、小组件同样要重签；文末注明真机与 7 天到期重签**尚未实测** |

## 我（lead）这一侧每次里程碑必跑的门禁

```bash
bash .agent/scripts/build.sh                     # BUILD OK，0 warning
python3 .agent/tools/check_code.py .             # 0 违规
bash .agent/scripts/test.sh                      # 需要全权限（pty），输出 TEST OK — 执行 N 个用例，失败 M
bash .agent/scripts/shoot.sh <name> [launch args]  # 截图
bash .agent/scripts/verify-notifications.sh 20x5   # M1b 起：pending 队列硬校验
bash .agent/scripts/verify-delete-clears-notifications.sh  # M4 起：删除/归档/清空清 pending
```

注：`verify-*` 两个脚本都依赖「通知权限已授予」。新模拟器首次要先让 App 请求一次并点允许，否则 pending 恒为 0。

截图后：`python3 .agent/tools/check_ui.py`（主色/网格取色 + 并排图），再人眼比对 `mockups/shots/`。
