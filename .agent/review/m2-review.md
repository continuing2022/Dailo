# M2 审查结论（lead）

范围：事项页、统计页、streak 语义收口、`--tab=` 参数、XCUITest 三条、M1b F1–F3 修复。

## 门禁实测

| 项 | 结果 |
| --- | --- |
| `build.sh` | `BUILD OK`（0 warning） |
| `check_code.py` | 72 文件 / 5337 行 / 0 违规 |
| `DailoTests` | **56 用例 0 失败**（43 → 56） |
| `DailoUITests` | **3 条全红**（见 W1） |
| `verify-notifications.sh 20x5` | `NOTIFICATIONS OK`：60 条、89.5h 跨度、严格升序、id 唯一 |
| 截图 | `.agent/shots/{today,tasks,stats}.png` |

## 通过项

- F1 snooze 不再被重排推迟：`NotificationScheduler` 重排时保留现存 snooze，容量扣减（有单测覆盖）。
- F2 🔥 缺字回退：拿不到 Apple Color Emoji 时退回 `flame.fill` + peach 着色。
- F3 窗口回到 7 天：`0..<rollingWindowDays`。
- 事项页结构与 `mockups/shots/tasks.png` 一致：筛选胶囊（全部/进行中/已归档）、图标块、标题+「重复 · 时间」、右箭头、底部提示「左滑可归档或删除」、悬浮 Tab 选中态正确。
- `--tab=tasks|stats|settings` 生效（截图即由它产出）；`--ui-test-reset` / `--ui-test-seed=habit` 生效（XCUITest 能拿到 Hero 0/1、streak 0）。

## 未通过

**W1（P0）XCUITest 三条全红 —— 标识符被容器覆盖**
- 证据：`DailoUITests/SmokeTests.swift:16/40/46` 三处 `XCTAssertTrue failed`；我加临时用例 dump 无障碍树（跑完已删），看到行内状态按钮的 identifier 是 `today.row.晨间散步`（本该是 `today.status.晨间散步`），且整行没有独立 `Other` 元素。
- 根因：`Dailo/Views/Today/TodayTaskRow.swift:33` 的 `accessibilityIdentifier(todayRow(...))` 加在行容器 HStack 上，SwiftUI 会把 id 下发给所有子元素，覆盖子元素自己的 id。
- 影响：用户点名要的 3 条冒烟等于没跑过，属"测试看着有、实际无效"，必须修好而不是放宽断言。

**W2（P1）统计页「按事项」缺元素**：稿子有 38pt 图标色块 + 「连续 N 天」副标题，实现只有名称+条+百分比（文档 §5.4 写得更简，以稿子为准）。

**W3（P1）演示数据太薄**：只 5 个事项（缺「拉伸」）、12 天历史、喝水 1 个时间点；热力图只出现灰/浅绿两级，验收时看不出 5 级配色。

**W4（P2）热力图空格子**：实现 `(239,239,239)` 中性灰，稿子 `(239,237,231)` 暖灰。

**W5（P2）无障碍文案**：`+` 按钮 label = `Add`；四个 Tab 按钮无中文 label。

## 结论

逻辑与工程门禁过关（56 单测 + 通知预算实测），但 UI 细节与 UI 自动化不达标：W1 必须在 M3 修掉（已写入 `.agent/prompts/05-m3.md` §0.4），W2–W5 一并返修。
