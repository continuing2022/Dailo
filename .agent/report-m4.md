# M4 实现与终验报告

日期：2026-11-13。未执行 git 操作；未修改 `docs/`、`mockups/`、`.agent/scripts/`、brief 或既有工具。按本任务的明确要求新增 `.agent/tools/make_icon.swift`。

## 交付结论

设置、JSON 导出/导入、图标和中文 README 已实现。交付构建 `BUILD OK`、0 warning；静态检查 0 违规。75 条单元测试与 3 条 UI 测试源码已编译，但 XCTest/XCUITest **未运行**：宿主无法创建 PTY。不能宣称“单测全绿”或“全部终验通过”。

## 实现清单

### 必修修复

- [x] B1：新增统一 `persistMutation(originalData:)`，删除、归档/更新、打卡、取消打卡、导入和清空均先保留完整数据，再记录统计并保存；失败回滚 tasks/checkIns/stats/version，成功后才刷新小组件、触发通知 hook。新增 `StoreReliabilityTests.testUnwritableStorageRollsBackEveryMutationAndStats`，用 storageURL 被目录占用的确定性写失败覆盖这五条路径。
- [x] B2：`recordStats()` 在变更入口调用；`save()` 只编码、原子写盘、更新文件修改时间，不再修改 stats 或刷新小组件。`testSaveOnlyPersistsWithoutRecordingStats` 检查保存前后数据完全一致，显式 recordStats 后才更新最佳纪录。
- [x] B3：新增 `@Published clockRevision`、`clockTick()`；App 每 60 秒、系统显著时间变化、scenePhase 进入 active 时触发。tick 刷新快照并经 hook 重排通知；前台继续先做外部版本/mtime 检查。新增可控时钟跨 03:59→04:00、Published 发射和通知 hook 测试。
- [x] B4：评估确认会把历史中未完成日变 neutral，导致两段完成记录被拼接。新增向后兼容的可选 `archivedOn: DateKey`，首次归档写当天，编辑归档事项保留日期，恢复时清除。连续天数、历史热力图及历史 occurringSlots 使用该日期，今天及以后不再安排。旧文件缺日期时以首次读取/导入当天补齐；原始归档时刻无法从旧 boolean 恢复。新增历史中间漏一天、归档后 best/current 仍为 2、该历史日完成率仍 50% 的回归测试。
- [x] W6：5 个事项；喝水仅 15:30；移除拉伸。今日 `2/5`、上午 `2/2`、下午 `1/2`、晚上 `0/1`、还有 3 件、下一件 `15:30 喝水 · 还有 1 小时`。保留 56 天生成窗口和五档历史；创建日调整到历史窗口之前，避免旧创建日截掉早期安排。
- [x] W7：大组件日期显示 `11月13日 周五`，未改变 Weekday 的热力图标签。
- [x] W8：原 StatsView 已有 104pt bottomContentInset；问题是首屏内容本身过高。本轮压缩统计卡 padding、模块/行间距及热力图间隙，保留 38pt 事项图标、26pt 热力格。五行及整卡现均在 Tab 上方。
- [x] W9：修复演示数据后五行首屏完整，晚上健身卡底与 Tab 之间有间隔，无需压缩今日行高。

### 设置与数据

- [x] Tab 4 替换占位页；分区白卡、权限行、黑色开关、稍后提醒菜单、导入/导出、版本/品牌/说明/许可、危险操作。
- [x] 权限显示已开启/已关闭/未请求；关闭时有行首黄点及黄色提示条；去设置打开 `UIApplication.openSettingsURLString`；设置页进入与 App 前台均读取实际权限。
- [x] 声音控制新排普通提醒、总结、稍后通知的 `content.sound`，以及 willPresent 的 `.sound`；修改后重排。
- [x] 角标只在开关开启时加入首次授权选项，重排时按剩余时间点数 setBadgeCount；关闭/清空置 0。系统已请求过但未允许角标时提示“到系统设置里允许角标”，可跳设置；未使用远程通知注册，也不为角标再次 requestAuthorization。
- [x] 总结为下一次 21:00 的单条 `dailo.summary`，与普通 60 条预算分开保留；普通/稍后最多 60，加总结最多 61，仍小于系统 64 上限。每次重排按总结所属日重新计算未完成数；关闭或清空会移除总结。
- [x] 稍后提醒 10/15/30 分钟；类别动作标题随设置重建，bootstrap 调用 setNotificationCategories。新点按使用新时长，既有稍后提醒保留原触发时间。重排会清除已删除/归档、已完成或被跳过时间点的失效稍后通知。
- [x] `fileExporter` 输出 UTF-8 JSON，默认 `dailo-backup-YYYYMMDD.json`，根对象为含 schemaVersion 的 DailoData。
- [x] `fileImporter` 使用 security-scoped URL；解码、schema、任务/时间点/记录引用校验通过后，独立弹出“会覆盖当前全部数据”二次确认。导入整体替换数据并递增版本，失败回滚。
- [x] 清空有二次确认，重排移除所有 pending、剩余数变 0、清角标、更新空快照并 reload timeline。通知偏好独立保留。

`settings.json` 位于 store 同目录（正常为 App Group `group.com.dailo.app`）：

| 字段 | 类型 | 默认值 |
| --- | --- | --- |
| soundEnabled | Bool | true |
| badgeEnabled | Bool | false |
| dailySummaryEnabled | Bool | false |
| snoozeMinutes | Int | 10，只允许 10/15/30 |

设置先验证并原子写盘，成功后再发布新状态；失败保留旧设置并提示。设置不放进 store.json，也不包含在 DailoData 备份中。

### 图标与 README

- [x] `.agent/tools/make_icon.swift` 用 CoreGraphics 绘制，ImageIO 输出 RGB PNG：1024 画布、米白 bg 色、62% 黑色圆角方块、224 圆角、白色圆头对勾。颜色读取 Assets，未引入第三方或位图生成服务。
- [x] 主产物：`Dailo/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png` 及 Contents.json。
- [x] 遵守 Assets 不编译的既有约定，另生成普通 PNG `AppIcon-60@2x.png`、`AppIcon-60@3x.png`，通过 Info.plist 的 CFBundleIcons 声明；BrandIcon.png 用于关于行。没有把 Assets 加回 target 编译。
- [x] 顶层 README 包含中文介绍、截图、Xcode 26/iOS 18 构建、测试与 PTY 条件、个人 Team/Bundle ID/App Group 配置、7 天原位重新 Run、数据位置、备份内容、通知预算、小组件预算和目录结构。明确真机签名尚未验证。

生成命令与结果：

```text
swiftc -module-cache-path .agent/ModuleCache .agent/tools/make_icon.swift -o .agent/tools/make_icon
.agent/tools/make_icon
ICON OK: 1024×1024 RGB / no alpha
sips -g pixelWidth -g pixelHeight -g hasAlpha Dailo/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png
pixelWidth: 1024
pixelHeight: 1024
hasAlpha: no
```

一次性可执行文件已移除，保留源脚本。模块缓存指定在工作区，避免宿主默认 clang cache 的权限错误。

## 本任务指定的十项终验

“未通过（验证阻断）”表示本轮没有运行结果，不能当作功能测试失败或通过。

| # | 项目 | 结论 | 证据/路径 |
| --- | --- | --- | --- |
| 1 | 加事项 ≤15 秒 | 通过（按任务允许的点击路径审查；未真人计时） | 默认每天 09:00：今天 + → 名称框输入 → 顶部保存，共 3 次点击加输入；改工作日再加 1 次。输入与保存无额外必填步骤。 |
| 2 | 20×5 pending ≤60 | 通过 | `--stress=20x5 --demo-now=16:00 --dump-notifications --verify-notification-removal`；真实 pending=60，见 `.agent/logs/m4-pending.json`。 |
| 3 | 删除/归档清 pending | 通过 | 目标删除 `2→0`、归档 `2→0`；总数 `60→60→60`，窗口用后续事项补齐；清空 `60→0`。见下方 JSON。 |
| 4 | 跨 04:00 | 未通过（XCTest 被 PTY 阻断） | 已编译 `StoreReliabilityTests.testClockTickPublishesAndMovesAcrossFourAMDateKey`；既有 `StreakCalculatorTests.testCheckInDateKeysRespectFourAMBoundary` 和 DateKeyTests 同保留。无执行结论。 |
| 5 | 三天全勾、第四天跳过仍 3 | 未通过（XCTest 被 PTY 阻断） | 已编译 `StreakCalculatorTests.testAllTasksSkippedIsNeutral`，断言为 3；`testCompletedSkipCompletedProducesFourDayGlobalStreak` 额外覆盖跳过后继续完成。 |
| 6 | 通知完成只勾当前点 | 未通过（XCTest 被 PTY 阻断） | 新增已编译 `NotificationSettingsTests.testDoneActionCompletesOnlyCurrentSlot`，直接调用实际 coordinator 响应入口，断言记录仅一个 slot、来源 notification，另一行未完成。调度按确认规则取消该事项当日后续通知，但不会勾掉其他点。 |
| 7 | 导出导入 round-trip | 未通过（XCTest 被 PTY 阻断） | 已编译 `BackupSettingsTests.testExportImportRoundTripRestoresTasksCheckInsStatsAndSnapshot`：导出→清空→导入→重读 store/snapshot，断言任务/记录/统计还原及快照 2/5；非法 schema/slot/JSON 测试也已编译。 |
| 8 | 三尺寸视觉 | 通过（App 内共享视图预览） | `.agent/shots/widget-small.png`、`widget-medium.png`、`widget-large.png`；全部肉眼查看。不是桌面 WidgetKit 实机截图。 |
| 9 | 小组件点圆后 App 同步 | 未通过（交互未实测，XCTest 被 PTY 阻断） | scene active 先 reloadIfChangedExternally，比较 mtime 和持久化 version，再 clockTick 刷快照/数字；保留 `StoreTests.testExternalVersionChangeReloadsWhenModificationDateIsUnchanged` 与 WidgetSharedTests 的交互服务测试，均已编译。 |
| 10 | 免费签名说明 | 通过（文档） | README 真机安装章节列出个人 Team、两个 Bundle ID、共享组、每 7 天重新 Run；实际设备与 7 天到期为“模拟器无法验证”。 |

压力数据用 16:00 作为固定 now，确保本轮实际时钟之后才触发，避免固定演示 14:20 排到已经过去的 14:30。首次 14:20 诊断曾出现 57 条 pending，属已经送达的历史触发点，不混用作最终 60 条证据。

真实系统通知中心导出的 `.agent/logs/m4-notification-acceptance.json`：

```json
{
  "before": 60,
  "deletedTaskBefore": 2,
  "deletedTaskAfter": 0,
  "afterDelete": 60,
  "archivedTaskBefore": 2,
  "archivedTaskAfter": 0,
  "afterArchive": 60,
  "afterClear": 0
}
```

完整条目在 `.agent/logs/m4-{pending,after-delete,after-archive,after-clear}.json`。诊断入口只在明确传入移除验证参数时运行，操作演示压力数据。

## docs/设计文档.md §14 原十条逐项结论

| 原条目 | 结论 | 本轮证据与缺口 |
| --- | --- | --- |
| 工作日 09:00/18:00 到点各收到一条 | 未通过（未完成到点双通知实测） | 已验证系统 pending 与预算，未逐一等待这两个时刻的送达。 |
| 通知完成仅勾对应时间点 | 未通过（XCTest 阻断） | NotificationSettingsTests.testDoneActionCompletesOnlyCurrentSlot 已编译。 |
| 三天全勾、第四天跳过仍 3 | 未通过（XCTest 阻断） | StreakCalculatorTests.testAllTasksSkippedIsNeutral 已编译。 |
| 00:30 归昨天、04:00 归今天 | 未通过（XCTest 阻断） | DateKeyTests、StreakCalculatorTests 与新增 clockTick 测试已编译。 |
| 20×5 pending ≤60 | 通过 | 系统导出 60，排序/截取最近窗口；预算外的条目按滚动策略补齐，不宣称 100 个提醒同时都在 pending。 |
| 拒绝权限→设置页黄条/跳设置 | 未通过（未完成拒绝权限交互实测） | 设置已接入实际权限读取、黄点、共用黄色 Banner 和系统设置 URL；本轮截图为真实未请求状态。 |
| 小组件三尺寸与点圆同步 | 未通过（视觉部分通过，交互未实测） | 三张共享视图预览已检查；桌面点圆与系统 timeline 刷新未验证，相关 XCTest 被阻断。 |
| 删除/归档通知清除 | 通过 | 系统中心目标条目均 2→0，清空后总数 0。 |
| 导出 JSON 可读 | 未通过（round-trip 测试未执行） | FileDocument、schema 校验、导入覆盖流程及单测均已编译；未操作系统 Files 导出/导入界面。 |
| 真机安装与 7 天重签验证 | 模拟器无法验证 | README 步骤已写；无连接真机、未做签名能力或 7 天到期实测。 |

## 验证命令和日志

- `bash .agent/scripts/build.sh`：`BUILD OK`，0 warning；最终输出 `.agent/logs/build-m4.log`。
- `python3 .agent/tools/check_code.py .`：98 个 Swift 文件、7381 行；超过 300 行文件 0，强解包/hex/待办标记/try!/fatalError/as!/@unchecked Sendable 全部 0。输出 `.agent/logs/check-code-m4.log`。
- `xcodebuild -list -project Dailo.xcodeproj`：exit 0；4 targets，Dailo/DailoWidgets 两个 Scheme；日志 `.agent/logs/project-list-m4.log`。
- `xcodebuild ... build-for-testing CODE_SIGNING_ALLOWED=NO`：exit 0，`** TEST BUILD SUCCEEDED **`；日志 `.agent/logs/build-for-testing-m4.log`。仅 Xcode 拷贝已签名 XCTest 系统 framework 的 stripping warning，应用交付 build.sh 为 0 warning。
- `bash .agent/scripts/test.sh`：最后一次 exit 65，`.agent/logs/test-20261113-153709.log`；结果摘要 `.agent/logs/test-m4-result.log`。在任何测试开始前，App runner 和 UI runner 均出现 `Pseudo Terminal Setup Error`。没有修改 Scheme、脚本或测试 target 规避。
- 直接为工具请求 PTY 也被宿主拒绝：`failed to openpty: PermissionDenied / Operation not permitted`，命令未启动。
- 已有测试只做两处需求/API 对齐：Demo 事项数期望由 6 改 5；默认稍后 10 分钟的相同断言改用新的带 minutes 参数 API。未弱化断言或跳过测试。

## 截图与像素自检

执行过 `bash .agent/scripts/shoot.sh <name> [参数]`，并逐张打开查看：

| 截图 | 自检 |
| --- | --- |
| `.agent/shots/settings.png` | 分组白卡、约 48pt 行、28pt 图标、权限值/系统设置、三开关与菜单、数据入口、关于小图标、清空红字。清空行整行在 Tab 之上。 |
| `.agent/shots/today.png` | 2/5、12 天、还有 3 件、下一件文案正确；三组五行均可见，无 Tab 重叠。 |
| `.agent/shots/stats.png` | 五档热力、五事项色块/连续/进度/百分比；最后健身行和卡片底完整。 |
| `.agent/shots/widget-small.png` | 2/5、还剩 3 件、下一件 15:30 喝水。 |
| `.agent/shots/widget-medium.png` | 2/5、12 天、午后散步/喝水两待办、页脚。 |
| `.agent/shots/widget-large.png` | 日期有周五、2/5、五行、两已勾、连续 12 天及下一件。 |

稿子为 393pt/2×、模拟器为 iPhone 17 的 402pt/3×，已按 pt 对照，不拿原始截图像素直接比较。保留真实系统状态栏；设置默认角标/总结关闭、权限未请求，与稿子的已开启状态不同。按任务要求声音改成开关，并保留额外关于说明；没有伪造权限状态。统计为满足整卡首屏可见使用更紧间距，历史分布与百分比是实际演示数据计算结果，不硬编码稿子的百分比。

## 主要新增/修改文件

新增：

- `Dailo/Models/AppSettings.swift`
- `Dailo/Store/SettingsStore.swift`、`DataBackup.swift`、`StoreIssue.swift`
- `Dailo/Views/Settings/SettingsView.swift`、`SettingsNotifications.swift`、`SettingsComponents.swift`
- `Dailo/Scheduler/NotificationAcceptance.swift`
- `DailoTests/StoreReliabilityTests.swift`、`BackupSettingsTests.swift`、`NotificationSettingsTests.swift`
- `.agent/tools/make_icon.swift`、AppIcon.appiconset、3 个普通 PNG 资源、`README.md`、本报告

修改：

- `Dailo/App/DailoApp.swift`、`RootView.swift`
- `Dailo/Store/Store.swift`、`DemoData.swift`
- `Dailo/Models/ReminderTask.swift`、`DailoData.swift`、`StatsPresentation.swift`、`TaskEditorState.swift`
- `Dailo/Streak/StreakCalculator.swift`
- `Dailo/Scheduler/NotificationBudget.swift`、`NotificationAction.swift`、`NotificationScheduler.swift`、`NotificationCoordinator.swift`、`NotificationPlanner.swift`、`NotificationDebugExporter.swift`
- `Dailo/WidgetShared/WidgetSnapshot.swift`
- `Dailo/DesignSystem/DailoMetrics.swift`、`Dailo/Resources/Info.plist`
- `DailoTests/StoreTests.swift`、`NotificationActionTests.swift`

## 遗留与边界

1. XCTest/XCUITest 需要可用 PTY 的宿主重跑；75+3 均未执行，不能给出通过结论。拒绝权限、文件选择器覆盖确认、通知按钮和桌面小组件交互仍需设备/UI 实测。
2. 真机安装、个人免费 Team 是否支持 App Group、真实通知声音/角标/专注模式及 7 天到期重签未验证。
3. 总结正文只能在 App/后台/动作触发重排时更新；iOS 本地通知不能在送达瞬间执行动态查询。长期不运行可能有滞后，README 已注明。
4. 旧 boolean 归档数据没有真实归档日期；本轮以首次读取/导入日补齐，无法还原未知历史时刻。
5. Assets 保持不编译；已用普通 PNG 配置个人安装图标，未做 App Store 资产校验或发布打包。
