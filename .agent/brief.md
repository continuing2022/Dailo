# Codex 工程契约 · Dailo（每次运行必读）

> 监控者（lead agent）会逐行审查你的产出：构建、单测、代码质量、UI 与设计稿的一致性。
> 你只负责实现，验收由监控者做。不要粉饰结果，报告里如实写。

## 0. 身份与边界

- 你是 Dailo iOS App 的**唯一实现者**。监控者负责定义任务、审查、提交。
- 唯一可写目录：`/Users/mac/commonSource/Dailo`（也是你的 cwd）。
- **绝对不要修改**：`docs/`、`mockups/`、`.agent/brief.md`、`.agent/run-codex.sh`、`.agent/scripts/`。
- **不要执行 `git commit` / `git checkout`**，改动留在工作区，监控者负责提交与回滚。
- 不要用 `brew install`、不要下载第三方依赖（无外网写权限，且方案要求零依赖）。

## 1. 需求来源（必须完整读完再动手）

- `docs/设计文档.md` — 功能与架构的**唯一事实来源**（尤其 §4 数据模型、§5 调度、§6 连续天数、§13 已确认决策、§14 验收清单）。
- `docs/UI设计.md` — 视觉的**唯一事实来源**（§3 设计 Token 的颜色/字号/圆角/间距、§4 组件、§5 页面、§7 图标）。
- `mockups/shots/*.png` — 视觉基准（`today.png`、`tasks.png`、`edit.png`、`stats.png`、`settings.png`、`widget-*.png`）。
- `mockups/html/*.html` + `mockups/css/app.css` — 视觉基准的 HTML 实现，可作为数值参考（颜色、字号、间距）。

冲突时优先级：`docs/` > `mockups/`。设计文档 §13 已确认决策 > 其余章节。

## 2. 环境事实（已验证，别浪费时间探测）

| 项 | 值 |
| --- | --- |
| Xcode | 26.3 (17C529)，Swift 6.2.4 |
| 模拟器 | iPhone 17，iOS 26.3，UDID `DF60D454-BCAB-4208-B7CE-E3E517BF74AE`（已启动） |
| 构建产物 | 固定 `-derivedDataPath .agent/DerivedData` |
| 签名 | 模拟器构建一律 `CODE_SIGNING_ALLOWED=NO` |
| 工具链 | 无 xcodegen / tuist / swiftlint / swift-format |
| 网络 | 无 |

**工程文件必须手写** `Dailo.xcodeproj/project.pbxproj`。优先使用 Xcode 16+ 的
`objectVersion = 77` + `PBXFileSystemSynchronizedRootGroup`（目录级同步），这样以后新增
`.swift` 文件不用改 pbxproj。写入后必须用 `xcodebuild -list -project Dailo.xcodeproj` 验证可解析。

## 3. 工程结构与命名

```
Dailo.xcodeproj/
Dailo/
  App/            DailoApp.swift, RootView.swift
  Models/         Task, TimeSlot, RepeatRule, CheckIn, DateKey, DailoData
  Store/          Store.swift（JSON 持久化 + 快照生成）
  Scheduler/      通知调度（M1 起）
  Streak/         StreakCalculator.swift（纯函数）
  DesignSystem/   DailoColor / DailoFont / DailoMetrics / 通用组件
  Views/          Today/ Tasks/ Editor/ Stats/ Settings/
  Resources/      Assets.xcassets, Info.plist（用 GENERATE_INFOPLIST_FILE 亦可）
DailoTests/       XCTest 单测
DailoWidget/      （M3 才加）
README.md
```

- Bundle ID：`com.dailo.app`；测试 target：`com.dailo.app.tests`；App Group：`group.com.dailo.app`。
- Scheme 名固定 `Dailo`，且必须是 **shared scheme**（提交到 `xcshareddata`），否则 `xcodebuild -scheme Dailo` 找不到。
- 每个文件单一职责；**单个文件不超过 300 行**，单个 View body 不超过 120 行。
- 目录放哪就要被 target 收进来：同步目录的例外规则要写清，别出现「文件在目录里但没编译」的情况。

## 4. 代码质量底线

- Swift 6 语言模式（`SWIFT_VERSION = 6.0`）。模型与纯逻辑是 `Sendable` 的 `struct/enum`；UI 与 Store 用 `@MainActor`。
- 禁止 `!` 强解包（测试里的 `try XCTUnwrap` 除外）、禁止 `try!`、禁止 `fatalError` 出现在正常路径。
- 错误必须被处理：持久化失败要能恢复（损坏文件 → 备份 + 空数据）并在 UI/日志可见。
- UI 文案用中文，代码标识符用英文。注释只解释「为什么」，不写「是什么」。
- 交付物里**不允许留 TODO/FIXME**；做不到的写进报告。
- 时间统一用 `Calendar`/`DateComponents`，**不要硬编码时区**；日期键以 04:00 为界（见设计文档 §6）。
- 视觉数值全部来自 `docs/UI设计.md` §3，写进 `DesignSystem`，**禁止在 View 里散落魔法数字/十六进制颜色**。

## 5. 每次交付前必须自己验证（不通过就别交）

```bash
bash .agent/scripts/build.sh          # 必须 BUILD OK
bash .agent/scripts/test.sh           # 必须 TEST OK
bash .agent/scripts/shoot.sh today    # 产物在 .agent/shots/today.png
```

截图后**用读图能力自己看一眼**，和 `mockups/shots/today.png` 对比：颜色、字号层级、圆角、
留白、行高、对齐。有明显偏差就先改再交。

`xcodebuild` 失败时读完整日志（不要只看 tail），按 `error:` 逐个修。

## 6. 交付物

1. 能构建、能跑、单测通过的代码。
2. `.agent/report-<任务名>.md`，必须包含：
   - 实现了什么（对照任务清单逐条打勾）
   - 改了/新增了哪些文件（路径列表）
   - 跑过的验证命令 + 真实结果（贴关键输出）
   - 截图路径与自检结论（哪些地方和设计稿还有差距）
   - 已知问题、技术债、留给后续里程碑的接口
3. 如果这次没做完：**保证工作区处于「能构建且单测通过」的状态**，没做完的部分明确写进报告。

## 7. 报告纪律

- 不许写「应该可以」「大概没问题」。只写你实际跑过、实际看到的结果。
- 如果你为了让测试通过而改了测试或绕过真实逻辑，必须显式说明——否则视为严重违规。
