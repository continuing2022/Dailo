# §14 验收清单对照表

状态：`未开始` / `代码已就绪` / `已验通过` / `模拟器无法验`
证据列写「谁跑的 + 命令/文件 + 关键数字」。

| # | 验收项（docs/设计文档.md §14） | 里程碑 | 状态 | 证据 |
| --- | --- | --- | --- | --- |
| 1 | 新建一条事项 ≤15 秒（点几下能完成） | M1a | 已验通过 | lead：`--open-sheet=new` 截图 + 无障碍树实测路径 = 点「+」→ 名称输入 → 「保存」共 3 次点击 + 1 段文字输入；XCUITest `testCreateTaskAppearsInList` 覆盖同一路径（M2 修 W1 后转绿） |
| 2 | 20 条事项 × 5 时间点 → pending ≤ 60 | M1b | 已验通过 | lead：`verify-notifications.sh 20x5` → **60 条**、严格升序、id 唯一、跨度 89.5h（M1b 时 92.5h），20×5=100 候选被预算截断 |
| 3 | 删除/归档事项后对应 pending 被清掉 | M1b | 代码已就绪 | `notificationMutationHandler` → `rescheduleNow()` 在 upsert/delete/archive 后都调用；待用「先 dump、删一条、再 dump」补一条实测（排到 M4 终验） |
| 4 | 跨 04:00 日界正确（03:59 归前一天） | M0/M2 | 已验通过 | `DailoTests/DateKeyTests`：`testBeforeFourBelongsToPreviousDay`、`testFourBelongsToCurrentDay`、跨月/跨年/闰年；M4 补「挂过夜 tick 后 UI 换天」（B3） |
| 5 | 连续三天全勾 → 3；第四天跳过 → 仍 3 | M2 | 已验通过 | `DailoTests/StreakCalculatorTests`：`testCompletedSkipCompletedProducesFourDayGlobalStreak`、`testAllTasksSkippedIsNeutral`、`testDayWithoutAnyScheduleIsNeutral`、`testPartialTaskOnFourthDayResetsGlobalStreak`；`DailoTests` 56 用例全绿 |
| 6 | 通知「完成」按钮只勾当前时间点 | M1b | 已验通过 | `NotificationActionTests`；`ReminderNotificationInfo` 解析 `taskID/slotID/dateKey` → `makeCheckIn(source: .notification)` 为 slot 级；`NotificationPlannerTests.testNotificationCompletionSuppressesRemainingTaskSlotsForDate` 验证只影响该任务当日剩余 |
| 7 | 导出 JSON 能导入还原（round-trip） | M4 | 未开始 | 待 M4 单测 |
| 8 | 小组件三尺寸视觉正确 | M3 | 未开始 | 待 `--widget-preview` 截图与 `mockups/shots/widget-*.png` 比对 |
| 9 | 点圆打卡后 App 数字同步 | M3 | 未开始 | 待 App 前台重载 mtime/version 机制单测 + 手动验 |
| 10 | 免费签名 7 天限制写进 README | M4 | 未开始 | 待 `README.md` |

## 我（lead）这一侧每次里程碑必跑的门禁

```bash
bash .agent/scripts/build.sh                     # BUILD OK，0 warning
python3 .agent/tools/check_code.py .             # 0 违规
bash .agent/scripts/test.sh                      # 需要全权限（pty），输出 TEST OK — 执行 N 个用例，失败 M
bash .agent/scripts/shoot.sh <name> [launch args]  # 截图
bash .agent/scripts/verify-notifications.sh 20x5   # M1b 起：pending 队列硬校验
```

截图后：`python3 .agent/tools/check_ui.py`（主色/网格取色 + 并排图），再人眼比对 `mockups/shots/`。
