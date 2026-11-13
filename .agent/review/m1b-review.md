# M1b 审查结论（lead）

范围：`Dailo/Scheduler/*`、`Dailo/Views/Shared/NotificationPermissionBanner.swift`、M1a 遗留 9 条（V1–V9）、`Store` hook 接线。

## 通过项（我实跑/实测）

| 项 | 证据 |
| --- | --- |
| 构建 | `bash .agent/scripts/build.sh` → `BUILD OK`（0 warning） |
| 静态巡检 | `check_code.py` → 57 文件 / 4036 行，0 违规（无强解包/hex/TODO/try!/fatalError） |
| 单测 | `bash .agent/scripts/test.sh`（全权限）→ `TEST OK — 执行 43 个用例，失败 0`（33 → 43） |
| 60 条预算 | `verify-notifications.sh 20x5` → pending **60**，严格升序、id 唯一、跨度 92.5h、无过期、无超 7 天 |
| V1 加号 | 截图量测 bbox 120×120px = **40pt**（基准 40×39），右上 (333,75) |
| V2 Hero 线 | 截图 Hero 内无分隔线；报告量测 `x=600, y=800…849` 全为 `(22,22,22)` |
| V3 分隔线 | 报告量测内缩 **5.7pt**（基准 5.5pt）；代码 `separatorHeight` 重命名 |
| V6 选中图标 | 截图取色 `(223,214,244)` = `#DFD6F4`，与基准 lilac **逐像素一致** |
| V7 TabBar | `RootView.swift:65` 改为 `proxy.safeAreaInsets.bottom` |
| V8 判重收敛 | `CheckIn.matches(taskID:slotID:dateKey:)`（`CheckIn.swift:35-39`），Store/Presentation/TaskStatus/DaySummary/Streak 全部改成它 |
| 跳过/归档过滤 | `ReminderTask.occurringSlots`（`ReminderTask.swift:39-47`）内聚 `!isArchived && !skips.contains(dateKey) && dateKey >= createdAt && repeat.occurs`，planner 调它 |
| 通知「完成」 | `NotificationCoordinator.swift:152-165`：写 `source: .notification` 的 slot 级 CheckIn → 重排 → `removeRemaining(taskID:dateKey:)`；planner 侧 `source == .notification` 时抑制该任务当日剩余 |
| 权限时机 | `requestAfterFirstTaskSave` 仅在 `notDetermined` 时请求 `.alert/.sound`；拒绝 → `permissionState = .denied` → `TodayView.swift:37` 渲染 `NotificationPermissionBanner` |
| 后台刷新 | Info.plist 实测 `BGTaskSchedulerPermittedIdentifiers=[com.dailo.app.refresh]`、`UIBackgroundModes=[fetch]` |

## 未通过 / 待修

1. **F1（P0，真 bug）snooze 被无限推迟**：`NotificationScheduler.reschedulePending`（`NotificationScheduler.swift:41-52`）把所有 `dailo.` pending 删掉后，把保留的 snooze 请求原样 `add` 回去。但 snooze 是 `UNTimeIntervalNotificationTrigger`，重新 add 会从当前时刻重新计时——重排频率远高于 10 分钟（打卡/切前台/通知送达/日界都触发），用户点「稍后」的提醒永远不到。修法：重排时不删 snooze，容量按现存 snooze 扣减，补「重排后 snooze fireDate 不变」单测。
2. **F2（P1）🔥 在模拟器渲染成缺字方框**：本机 runtime 没有 Apple Color Emoji（`simctl spawn booted ls /System/Library/Fonts` 无 emoji 字体）。截图证据：Hero 右上角是 `[?]` 方框。修法：`UIFont(name: "AppleColorEmoji", size: 12)` 探不到就回退 `flame.fill` + peach 着色。
3. **F3（P2）窗口 8 天**：`NotificationPlanner.plan` 用 `0...rollingWindowDays`（0…7 = 8 个自然日），文档写「未来 7 天」。改成 `0..<rollingWindowDays`，并同步改 `NotificationPlannerTests.testSevenDayWindowIncludesFinalMinuteAndExcludesNextDay` 的边界。

## 环境限制（不算代码问题）

- 模拟器 `BGTaskScheduler.submit` 返回 `BGTaskSchedulerErrorDomain error 1`，App 不崩溃（真机才能验）。
- 锁屏通知到点送达、锁屏动作点击需真机。

**结论**：M1b 主干可信、有硬证据；F1 必须修（已并入 M2 任务书 §0.5）。M2 派生。
