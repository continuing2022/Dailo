# M1b 实现报告

日期：2026-11-13

## 实现清单

### M1a 审查遗留

- [x] V1：加号由 52 pt 改为 40 pt。
- [x] V2：删除 Hero 进度条与「下一件」之间的分隔线及专用 metrics。
- [x] V3：列表分隔线改为距卡片边缘约 6 pt，并将复用的常量改名为 `separatorHeight`。
- [x] V4：已完成标题统一使用 `cardTitle`（15/600），仅改为 muted 色。
- [x] V5：Hero 使用 `🔥` 字符，不再使用 `flame.fill`。
- [x] V6：编辑页选中图标块使用任务色实色填充和黑色描边。
- [x] V7：TabBar 的底部 offset 改为读取 `safeAreaInsets.bottom`。
- [x] V8：新增 `CheckIn.matches(taskID:slotID:dateKey:)`，Store、TodayPresentation、TaskStatus、DaySummary、StreakCalculator 全部复用；新增整天打卡覆盖同任务当天所有时间点的测试。
- [x] V9：任务颜色改为 `DailoTaskColor` 强类型枚举，删除字符串映射和静默 faint 回落；删除未用/语义不符 metrics。

### 通知调度

- [x] 注册 `dailo.reminder` category，以及「完成」/「稍后 10 分钟」动作；delegate 在 App 初始化时设置。
- [x] 通知标题、时间点 label/`HH:mm` 副标题、默认声音、category 和 `taskID/slotID/dateKey/kind` userInfo 已接入。
- [x] `NotificationPlanner` 纯函数展开当前 DateKey 到第 7 天，过滤已打卡、跳过日、归档项及 `now + 5s` 内的时间点，按触发时间和稳定 ID 排序。
- [x] 常规提醒和 snooze 共用 60 条总预算；现有 snooze 优先保留，新 snooze 在满额时淘汰最晚的常规提醒。
- [x] 重排先清理所有 `dailo.` pending，再保留有效 snooze 并重建常规提醒。
- [x] Store 打卡/取消/增删改后 0.3 秒 debounce 重排；前台、日界、通知送达和后台刷新也会推进窗口。
- [x] 通知「完成」写 `.notification` 来源的 slot CheckIn，并持续抑制同任务同日剩余提醒；「稍后」只排 +10 分钟通知，不写 CheckIn。
- [x] 首次成功保存第一条事项后才请求 `.alert/.sound` 权限；拒绝状态在今日页显示可复用 `NotificationPermissionBanner`，按钮跳系统设置；每次回前台刷新权限状态。
- [x] `BGAppRefreshTask` 注册为 `com.dailo.app.refresh`；Info.plist 包含 permitted identifiers 和 fetch background mode；前后台均提交下一次请求。
- [x] `--demo-data` / `--debug-notifications` 下支持 `--dump-notifications`；`--stress=20x5` 生成 100 个候选并分散到 7 天。

## 64 条预算计算

`NotificationBudget` 集中定义 60 条、7 天、5 秒、10 分钟、0.3 秒 debounce、所有 ID/category/action 前缀和后台刷新 ID。每次重排先读取尚未触发的 snooze，按触发时间保留最多 60 条；常规提醒容量为 `60 - snoozeCount`。新 snooze 到来且已满 60 条时，优先移除最晚的常规提醒。因此 App 自己维护的 pending 总数不超过 60，仍低于系统 64 条硬限制并保留 4 条系统余量。

## 权限流程

启动只登记 category 和读取状态，不主动弹窗。Store 首次从 0 条事项成功保存到 1 条后触发授权请求；授权成功后立即重排，未决定或拒绝时调度器直接返回且不崩溃。拒绝时今日页顶部显示 butter 提示条「通知已关闭，到点不会提醒」及「去设置」。调试 dump 使用 provisional 授权，仅在指定调试参数下生效，避免自动化验证卡在系统弹窗。

## pending.json 实测

实际执行：

```bash
xcrun simctl launch --terminate-running-process DF60D454-BCAB-4208-B7CE-E3E517BF74AE \
  com.dailo.app --demo-data --debug-notifications --stress=20x5 --dump-notifications
```

5 秒后导出到 App 容器 `Documents/Notifications/pending.json`。本轮实测摘要：

- `count`: **60**
- 首条：`2026-11-13T06:30:00Z`（本地 14:30）
- 末条：`2026-11-17T03:00:00Z`（本地 11:00）
- 20×5 候选：100；最终 pending：**60**，按 `fireDate` 升序。

取文件命令：

```bash
APP_DATA=$(xcrun simctl get_app_container DF60D454-BCAB-4208-B7CE-E3E517BF74AE com.dailo.app data)
cp "$APP_DATA/Documents/Notifications/pending.json" ./pending.json
```

## 单测

新增覆盖：

- 第 7 天 23:59 纳入、第 8 天 00:01 排除。
- 已打卡 slot、过期和 `now + 5s` 边界不排。
- 跳过日不排；通知动作完成后同任务同日剩余 slot 不排。
- 20×5 输出 60 条且时间升序。
- 相同输入生成稳定 ID。
- done userInfo 解析出的 CheckIn 含正确 dateKey/slotID/`.notification`。
- snooze 为 +10 分钟且不改变 CheckIn 集合。
- `slotID == nil` 的整天打卡覆盖当天全部时间点。

## 文件变更

新增：

- `Dailo/Models/DailoTaskColor.swift`
- `Dailo/Scheduler/NotificationBudget.swift`
- `Dailo/Scheduler/NotificationPlanner.swift`
- `Dailo/Scheduler/NotificationAction.swift`
- `Dailo/Scheduler/NotificationScheduler.swift`
- `Dailo/Scheduler/NotificationCoordinator.swift`
- `Dailo/Scheduler/NotificationDebugExporter.swift`
- `Dailo/Scheduler/BackgroundRefreshManager.swift`
- `Dailo/Views/Shared/NotificationPermissionBanner.swift`
- `Dailo/Resources/Info.plist`
- `DailoTests/NotificationPlannerTests.swift`
- `DailoTests/NotificationActionTests.swift`

修改：

- `Dailo.xcodeproj/project.pbxproj`
- `Dailo/App/DailoApp.swift`
- `Dailo/App/RootView.swift`
- `Dailo/DesignSystem/DailoColor.swift`
- `Dailo/DesignSystem/DailoMetrics.swift`
- `Dailo/Models/CheckIn.swift`
- `Dailo/Models/DateKey.swift`
- `Dailo/Models/ReminderTask.swift`
- `Dailo/Models/TaskEditorState.swift`
- `Dailo/Models/TaskStatus.swift`
- `Dailo/Models/TodayPresentation.swift`
- `Dailo/Scheduler/ReminderScheduling.swift`
- `Dailo/Store/DemoData.swift`
- `Dailo/Store/Store.swift`
- `Dailo/Streak/StreakCalculator.swift`
- `Dailo/Views/TaskEditor/TaskEditorAppearanceSection.swift`
- `Dailo/Views/TaskEditor/TaskEditorTimeSection.swift`
- `Dailo/Views/TaskEditor/TaskEditorView.swift`
- `Dailo/Views/Today/TodayHero.swift`
- `Dailo/Views/Today/TodaySections.swift`
- `Dailo/Views/Today/TodayTaskRow.swift`
- `Dailo/Views/Today/TodayView.swift`
- `DailoTests/StoreInteractionTests.swift`
- `DailoTests/TaskEditorStateTests.swift`
- `DailoTests/TestFixtures.swift`

未修改 `docs/`、`mockups/`、`.agent/scripts/`。

## 验证结果

- `bash .agent/scripts/build.sh`：**BUILD OK**，脚本输出 0 warning。
- `xcodebuild ... build-for-testing`：exit 0，App 和全部测试源码编译成功；输出仅有 Xcode 对已签名 XCTest 系统库“不 stripping”的工具链 warning。
- `bash .agent/scripts/test.sh`：测试 runner 未启动；`.agent/logs/test-20261113-140407.log` 为宿主限制 `Pseudo Terminal Setup Error / Operation not permitted`，与 M1a 同一环境问题，未修改脚本、scheme 或测试绕过。
- `python3 .agent/tools/check_code.py .`：57 个 Swift 文件、4036 行；0 个 >300 行文件；无强解包、hex、TODO/FIXME、`try!`、`fatalError`、`as!`、`@unchecked Sendable`。
- `plutil` 检查构建产物 Info.plist：`BGTaskSchedulerPermittedIdentifiers = [com.dailo.app.refresh]`，`UIBackgroundModes = [fetch]`。
- `xcodebuild -list -project Dailo.xcodeproj`：工程可解析，存在 Dailo scheme 和 Dailo/DailoTests targets。

## 截图与像素自检

- 今日页：`.agent/shots/today.png`
- 编辑页：`.agent/shots/edit.png`
- 图片均为 1206×2622（iPhone 17，3x）。
- 加号黑色圆边界为 `x=1026...1145, y=244...363 px`，即 120×120 px = 40×40 pt；换算到 393 pt 宽基准，左侧为 333 pt。
- 上午卡片分隔线为 `x=78...1127 px`，卡片边缘约 `x=61...1145 px`，左右内缩约 5.7 pt；线高 3 px = 1 pt。
- Hero「下一件」上方中央 `x=600, y=800...849 px` 全部为 `(22,22,22)`，没有分隔线。
- 编辑页选中 lilac 图标块像素为 `(223,214,244)`，即任务指定实色。
- TabBar 白色主体最下沿 `y=2549 px`，距 2622 px 屏幕底部约 24.3 pt，符合动态 safe-area offset 后的目标位置。

## 未验证项与已知问题

- 未连接真机，未验证系统实际择机执行 BGAppRefreshTask、锁屏通知到点送达及锁屏动作；模拟器 submit 实测返回 `BGTaskSchedulerErrorDomain error 1`，已记录日志且 App 不崩溃。
- 宿主提供的 iOS 26.3 模拟器 runtime 中未找到 Apple Color Emoji 字体文件；源码和 UIKit/CoreText 均使用 `🔥` 字符，但截图中该 glyph 回退为缺字方框。真机需复核彩色 emoji 显示；代码未回退到 SF Symbol。
- XCTest 用例全部编译，但因宿主禁止创建伪终端，本轮无法取得真实执行用例数。
