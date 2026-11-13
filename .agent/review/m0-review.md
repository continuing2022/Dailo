# M0 审查记录（lead）

日期：2026-11-13 · 审查对象：commit 基线 8770cf8 之后 codex 产出的 59 文件 / 1763 行 Swift

## 一、门禁结果（我自己跑的，不是采信 codex 自述）

| 门禁 | 命令 | 结果 |
|---|---|---|
| 构建 | `bash .agent/scripts/build.sh` | BUILD OK，0 warning |
| 单测 | `bash .agent/scripts/test.sh`（需 danger-full-access，pty） | TEST OK — 执行 27 个用例，失败 0 |
| 静态巡检 | `python3 .agent/tools/check_code.py` | 无 >300 行文件、无强解包、无 TODO/try!/fatalError |
| 资源编译 | `xcrun actool --compile /tmp/actool-test ... Dailo/Resources/Assets.xcassets` | exit 0，产出 Assets.car（**沙箱内失败，全权限正常**） |

结论：codex 报告里「单测跑不起来」「actool 用不了」都是 DSH 沙箱限制，不是代码问题。但由此得出一个错误决策：把 Assets 排除出 target、颜色改硬编码 —— 这个必须纠正（见 P1-4）。

## 二、问题清单

### P0-1 整页底色错（用户一眼可见）
- 现象：模拟器截图左侧/右侧/底部取色 `(248,248,248)` 中性灰，基准稿 `(245,243,239)` 暖米白；两层径向光完全不可见。主色统计：实现 `#FFFFFF 30%`，基准 `#FFFFFF 19.2% + #F5F3EF 7.7%`。
- 根因：`Dailo/App/RootView.swift:44` 用 `TabView` 承载四个页面。iOS 18 的 `TabView` 自带不透明背景（`UITabBarController.view` 的 systemBackground），把 `ZStack` 底层的 `DailoBackground()` 盖住了。`.toolbar(.hidden, for: .tabBar)` 只隐藏胶囊，不去背景。
- 修法：既然 TabBar 本来就是自绘的，`TabView` 没有存在价值 → 改为 `ZStack { DailoBackground(); switch selection { ... } }`，页面切换可加 `.transition(.opacity)`，状态用现有 `@State selection`。

### P1-2 已完成行多出「· 已完成」后缀
- `Dailo/Views/Today/TodayTaskRow.swift` 的 `stateSuffix` 对 `.done` 返回 "已完成"。基准稿已完成行只有重复摘要（「每天」），没有后缀；状态已经由黑底白勾 + muted 文字表达。
- 修法：删掉 `.done` 后缀；`.missed` 的「已错过」保留（稿子里有）。

### P1-3 Hero 阴影明显偏重
- 规范：`0 22px 44px -26px rgba(0,0,0,.65)`，负 spread 会把阴影收紧到卡片边缘。SwiftUI 的 `.shadow` 没有 spread，当前 `radius 22 / y 12 / opacity .42` 等价于把阴影铺开，视觉上 Hero 周围一圈明显灰雾。
- 修法：收 radius/y、降 opacity，截图对照基准稿调到看不出灰环为止（建议起点 radius 16 / y 8 / opacity 0.30）。

### P1-4 颜色绕开 Assets（违反 UI设计.md §9）
- 现状：`Dailo/DesignSystem/DailoColor.swift` 手写 sRGB 字面量；Assets.xcassets 里 19 个 colorset 齐全但被 pbxproj 的 `membershipExceptions` 排除在编译外。
- 问题：两套颜色，改一处不会同步，迟早漂移；也违反「颜色全进 Assets.xcassets」。
- 修法（沙箱友好）：加 `.agent/tools/gen_colors.py`，从 colorset 的 `Contents.json` 生成 `DailoColor.swift`（文件头 `// GENERATED from Assets.xcassets — 改颜色请改 colorset 后重跑脚本`）。颜色单一来源 = colorset；生成器可离线跑；actool 由 lead 在全权限下验证。

### P2-5 完成判定逻辑三处重复
`TodayPresentation.swift:70-72`、`TaskStatus.swift:26-28`、`StreakCalculator.swift:69-71` 各写了一遍「taskID 相同且（slotID 为空或相等）」。抽成一个 `CheckInSet.isDone(taskID:slotID:dateKey:)`，三处共用。

### P2-6 `slotID == nil` 的语义没定死
三处都把 nil 当成「整条事项完成」。§13 Q1 明确「每个时间点单独打卡」，nil 只应来自「整条完成」这种不该存在的写入。M1 接入打卡时要么禁用 nil，要么明确它的语义并写进模型注释 + 单测。

### P2-7 凌晨时段归类和排序不一致
`DayPeriod(hour:)` 把 0–3 点判成「上午」，但 `date(atHour:)` 把 0–3 点排到次日。于是 00:30 的时间点会出现在「上午」分组的最后一行（按 scheduledAt 排序在末尾），下一个自然日的 07:30 又会排到它前面。M1 时间点选择器如果允许 00:00–03:59，必须先定规则（建议：单独「凌晨」分组 or 时间选择器下限 04:00）。

### P2-8 可访问性缺失
状态圆钮/「补勾」胶囊是 `Button` 但无 `accessibilityLabel`；任务行没有合并朗读；无 Dynamic Type 支持（全部 `.system(size:)` 固定字号）。M1 补 label（「打卡：喝水 15:30」这类），Dynamic Type 可以列为 v1.1。

## 三、值得肯定的部分
- 分层干净：Models / Store / Streak / Scheduler(protocol) / DesignSystem / Views，没有跨层引用。
- 值类型 + `Sendable` + `@MainActor Store`，Swift 6 严格并发没有报错。
- 编码规范：无强解包、无 `try!`、无 `fatalError`、无 TODO，文件都在 300 行内。
- 存储容错（损坏文件备份 + schemaVersion 校验）、demo 数据隔离（`store-demo.json` + 冻结时间）都是加分项。
- 27 个单测覆盖重复规则/日界/连续天数/状态判定，能跑且全绿。

## 四、给 codex 的下一步
M1a：修 P0-1 / P1-2 / P1-3 / P1-4 + 打卡交互 + 新建编辑 sheet + 重复规则编辑 + 删除。
M1b（下一轮）：通知调度（64 条预算 / 权限 / 通知「完成」动作 / BGAppRefresh）。
