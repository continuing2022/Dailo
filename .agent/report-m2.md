# M2 实现报告

日期：2026-11-13

## 实现清单

### M1b 审查项

- [x] F1：通知重排只移除普通 `dailo.` 请求，现存 snooze 不再删除、重加；普通提醒容量按现存 snooze 数扣减。
- [x] F1 单测：`NotificationSchedulerPolicyTests` 验证重排决策保留 snooze 标识及原始 `fireDate`。
- [x] F2：新增共享 `DailoFlame`。只有 `AppleColorEmoji` 能解析火焰、且字体文件真实存在时才渲染 emoji；当前模拟器回退为同尺寸 `flame.fill` + `peach`，截图中不再出现缺字符方框。
- [x] F3：通知窗口改为 `0..<7`，即今天及之后 6 个 DateKey；边界测试改为第 7 个自然日 23:59 纳入、第 8 个自然日 00:01 排除。

### 连续天数与持久化

- [x] 新增纯函数 `taskStreak`、`globalStreak`、`globalSummary`。
- [x] 任务级：当天所有 slot 完成才递增；部分/未完成归零；重复规则不命中和跳过日为中性日。
- [x] 全局：当天所有未跳过且有安排的任务完成才递增；任一未完成归零；全部跳过或完全无安排为中性日。
- [x] 起点取最早相关 check-in DateKey 与最早任务创建 DateKey 的较晚者；所有跨日均复用 `DateKey` 的 04:00 日界。
- [x] 首页只显示全局连续。当天尚未全部完成时只结算到昨天；当天全部完成后才把今天加一，避免白天提前断签。
- [x] `DailoData.stats` 持久化 `bestStreak` / `bestStreakDate`，自定义解码保证旧 JSON 缺字段时使用默认值。
- [x] `Store.save()` 编码前调用 `StreakRecorder.observe`；历史最佳只提高、不因断签降低。

### 跳过

- [x] 今日行 context menu 增加“今天跳过”/“取消跳过”。
- [x] 跳过后保留行位置，显示灰色“已跳过”，隐藏打卡控件且不可打卡。
- [x] 分组计数、Hero 完成数和总数排除跳过 slot；下一件跳过它们；全部跳过显示“今天已全部跳过”。
- [x] 通过 `store.upsertTask` 写入 `task.skips`，沿用 Store mutation hook 触发通知重排。
- [x] 单测覆盖 Today pending/next 移除、分组计数排除、通知不排、取消后 Today 和通知恢复。

### 事项页

- [x] 标题、40pt 黑色加号、全部/进行中/已归档筛选胶囊。
- [x] 卡片行包含任务色图标、标题、重复摘要、箭头；支持每天、工作日、自定义、仅一次日期摘要。
- [x] 进行中项支持归档/删除，已归档项支持恢复/删除；删除有二次确认。
- [x] 点击行打开现有编辑 sheet；空筛选结果显示引导卡。
- [x] 列表容器与行、加号均有集中定义的 accessibility identifier。
- [x] `--tab=tasks` 启动参数。

### 统计页

- [x] 当前全局连续与持久化最佳纪录双卡；最佳卡显示刷新日期。
- [x] 8×7 热力图按列表示周、行表示周一到周日；当前周未来日期透明留空。
- [x] 热力图窗口从当前周向前取 8 个自然周；统计完成率另用“含今天、向前 56 天”的固定窗口。
- [x] 色阶按 0、25%、50%、75%～100% 映射为 `line` 和三档 `mint` 不透明度。
- [x] 每格 accessibility label 包含日期和完成数，未做可选点击弹窗。
- [x] 按事项完成率 = 完成天数 / 非跳过的有安排天数，降序排列；行内显示图标、任务级当前连续、进度条和百分比。
- [x] `--tab=stats` 启动参数。

### UI 冒烟测试

- [x] 新增 `DailoUITests` UI Testing Bundle，bundle id `com.dailo.app.uitests`，依赖 App target，并加入共享 scheme Test action。
- [x] `--ui-test-reset` 使用 `temporaryDirectory/ui-test/store.json`，启动前清空目录。
- [x] `--ui-test-seed=habit` 写入固定的“晨间散步”每天 09:00 事项。
- [x] 所有指定 identifier 集中在 `DailoAccessibilityID.swift`。
- [x] 三条 SmokeTests 已实现；元素存在断言均使用 `waitForExistence(timeout: 3)`，值变化用 3 秒 predicate expectation，无硬编码 sleep，且 `continueAfterFailure = false`。

## 热力图算法

`StatsCalculator.heatmapDates` 先求今天在周一到周日中的行下标，再回退到 7 周前的周一，连续生成 56 个 DateKey。渲染时索引 `column * 7 + row`，因此每列是一周、每行固定星期。大于今天的日期保留网格位置但用透明色。

每个过去日期先筛出“重复规则命中、未归档、未跳过”的任务，再以“任务所有 slot 均有匹配 check-in”为任务当天完成。完成任务数除以有安排任务数得到热力图比例；没有安排或零完成均使用 `line`。

按事项完成率使用另一条 `recentDates` 序列：从今天向前 55 天到今天，共 56 天，避免周对齐产生未来日进入分母。

## 单测清单

- 连续三天完成、第四天跳过、第五天完成得到 4。
- 多 slot 任务第四天只完成一半，全局归零。
- 全天所有任务跳过为中性日。
- 当天没有安排为中性日。
- 03:59 / 04:00 DateKey 日界。
- 任务级多 slot 完成与跳过语义。
- best 断签后保持，并经过 Store JSON 再加载仍保持。
- 旧 JSON 无 `stats` 字段默认解码。
- 最近 56 天日期序列跨月、跨年且无重复。
- 热力图 56 格、周一开列、周日结束、未来格标记。
- 事项完成率分母排除跳过日并按比例降序。
- Today 跳过状态、计数、取消恢复。
- 跳过不排通知，取消跳过恢复通知。
- snooze 重排保留原 fireDate。
- 7 天通知窗口边界。
- 事项重复摘要格式。

## 文件变更

主要新增：

- `Dailo/DesignSystem/DailoAccessibilityID.swift`
- `Dailo/DesignSystem/DailoFlame.swift`
- `Dailo/Models/StatsPresentation.swift`
- `Dailo/Streak/StreakRecorder.swift`
- `Dailo/Views/Tasks/*`
- `Dailo/Views/Stats/*`
- `DailoTests/NotificationSchedulerPolicyTests.swift`
- `DailoTests/StatsCalculatorTests.swift`
- `DailoTests/TaskSummaryFormatterTests.swift`
- `DailoUITests/SmokeTests.swift`

主要修改：

- `Dailo.xcodeproj/project.pbxproj`
- `Dailo.xcodeproj/xcshareddata/xcschemes/Dailo.xcscheme`
- `Dailo/App/DailoApp.swift`
- `Dailo/App/RootView.swift`
- `Dailo/Models/DailoData.swift`
- `Dailo/Models/ReminderTask.swift`
- `Dailo/Models/TodayPresentation.swift`
- `Dailo/Scheduler/NotificationPlanner.swift`
- `Dailo/Scheduler/NotificationScheduler.swift`
- `Dailo/Store/Store.swift`
- `Dailo/Streak/StreakCalculator.swift`
- `Dailo/Views/Today/*`
- `Dailo/Views/TaskEditor/*`
- 对应 XCTest 文件。

未修改 `docs/`、`mockups/`、`.agent/scripts/`、`.agent/tools/`。

## 验证结果

- `bash .agent/scripts/build.sh`：**BUILD OK**；脚本未输出 warning。
- `xcodebuild ... build-for-testing`：exit 0；`Dailo`、`DailoTests`、`DailoUITests` 全部编译成功。日志：`.agent/logs/build-for-testing-m2.log`。
- `xcodebuild -list -project Dailo.xcodeproj`：工程可解析；targets 为 Dailo / DailoTests / DailoUITests，共享 scheme 为 Dailo。
- `python3 .agent/tools/check_code.py .`：72 个 Swift 文件、5337 行；0 个超 300 行；强解包、hex、TODO/FIXME、`try!`、`fatalError`、`as!`、`@unchecked Sendable` 均为 0。
- `bash .agent/scripts/test.sh`：**未实际运行测试用例**。宿主在启动 test runner 时返回 `Pseudo Terminal Setup Error`，exit 65；真实日志为 `.agent/logs/test-20261113-142315.log`。未修改测试脚本或 scheme 绕过。

## 截图与自检

- 今日：`.agent/shots/today.png`
- 事项：`.agent/shots/tasks.png`
- 统计：`.agent/shots/stats.png`
- 三张均为 1206×2622（iPhone 17，3x）；设计稿为 393×852 的 2x 基准，按点尺寸和比例对照。

自检结论：

- 事项页的标题、加号、筛选胶囊、68pt 卡片、44pt 图标块、圆角、阴影和左右边距与稿子层级一致。当前 DemoData 只有 5 条事项，稿子有 6 条；这是演示数据差异，不是列表布局缺项。
- 统计页双卡、热力图 26pt 方格/4pt 间距、卡片圆角和底部浮动 Tab 与稿子接近。任务要求指定 4 档语义色，因此实现未采用稿子中的黑色最高档；完成率使用真实 demo 记录计算，数值与稿子的静态 94/91/78 等示例不同。
- 统计事项行按任务书加入图标与任务连续摘要，比稿子纯文字行更高，第 5 条需轻微向上滚动才能完整看到；底部已有 content inset，不会被 Tab 永久遮挡。
- 今日页火焰已在无 Emoji 字体的 runtime 中回退为 peach `flame.fill`，外形尺寸与文字基线对齐，不再出现方框。
- 模拟器设备为 iPhone 17，状态栏/灵动岛及可用高度与 393×852 稿子不同；内容区间距按统一 token 保持。

## 未做项与已知限制

- 热力图点击弹出详情是任务书中的可选项，本轮使用完整 accessibility label 交付。
- 因宿主 PTY 限制，XCTest 与 XCUITest 只完成编译，未取得真实运行通过数；需 lead 在可启动 test runner 的环境复跑。
- 未修改设置页占位实现；不属于 M2 范围。
