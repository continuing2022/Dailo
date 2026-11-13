# M1a 实现报告

日期：2026-11-13

## 实现清单

- [x] FIX-1：移除承载页面的 `TabView`，改为 `ZStack + switch`，保留自绘悬浮 Tab 与淡入淡出。
- [x] FIX-2：已完成行不再显示「· 已完成」，错过行仍显示「已错过」。
- [x] FIX-3：收紧 Hero 阴影；最终参数为 radius 12 / y 4 / opacity 0.18。
- [x] FIX-4：新增 colorset → Swift 生成器，19 个颜色 API 全部由 Assets 数据生成，支持 `--check`。
- [x] 今日页按具体 `slotID` 打卡、取消和错过补勾；写入来源为 `.app`，每次变更立即持久化。
- [x] 打卡后即时刷新 Hero、分区计数、下一件与连续天数；使用 0.28s / damping 0.72 spring，并接入 light / success 触感。
- [x] 新建 / 编辑大尺寸 sheet：名称、12 图标、6 颜色、4 种重复规则、自定义星期、仅一次日期、多时间点、上下保存和编辑态删除。
- [x] 名称、时间点、自定义星期校验；时间点排序并按 hh:mm 去重；编辑时保留既有 slot ID。
- [x] 今日行长按菜单提供编辑 / 删除；删除事项会级联清理其全部 check-in 并写盘。
- [x] 解析 `--open-sheet=new`、`--open-sheet=edit`、`--demo-now=HH:mm`；编辑截图入口会定位「健身」。
- [x] 无任何事项时显示带图标、引导语与「新建第一个事项」按钮的空态卡。
- [x] 新增测试覆盖编辑器校验、重复切换保留 slots、保存字段与去重、打卡幂等/取消、删除级联、下一件顺延。

## 文件变更

新增：

- `.agent/tools/gen_colors.py`
- `Dailo/DesignSystem/DailoHaptics.swift`
- `Dailo/Models/DailoTaskCatalog.swift`
- `Dailo/Models/TaskEditorState.swift`
- `Dailo/Views/TaskEditor/TaskEditorShared.swift`
- `Dailo/Views/TaskEditor/TaskEditorHeader.swift`
- `Dailo/Views/TaskEditor/TaskEditorNameSection.swift`
- `Dailo/Views/TaskEditor/TaskEditorAppearanceSection.swift`
- `Dailo/Views/TaskEditor/TaskEditorRepeatSection.swift`
- `Dailo/Views/TaskEditor/TaskEditorTimeSection.swift`
- `Dailo/Views/TaskEditor/TaskEditorTimePicker.swift`
- `Dailo/Views/TaskEditor/TaskEditorView.swift`
- `DailoTests/TaskEditorStateTests.swift`
- `DailoTests/StoreInteractionTests.swift`

修改：

- `Dailo/App/DailoApp.swift`
- `Dailo/App/RootView.swift`
- `Dailo/DesignSystem/DailoColor.swift`（生成文件）
- `Dailo/DesignSystem/DailoFont.swift`
- `Dailo/DesignSystem/DailoMetrics.swift`
- `Dailo/Models/CheckIn.swift`
- `Dailo/Store/DemoData.swift`
- `Dailo/Store/Store.swift`
- `Dailo/Views/Today/TodayView.swift`
- `Dailo/Views/Today/TodaySections.swift`
- `Dailo/Views/Today/TodayTaskRow.swift`

未修改 `docs/`、`mockups/`、`.agent/scripts/`。

## 验证结果

### 构建与静态检查

- `bash .agent/scripts/build.sh`：`BUILD OK`，0 warning。
- `xcodebuild ... build-for-testing -quiet`：exit 0；App 与测试 target、全部新增测试均编译成功。
- `python3 .agent/tools/gen_colors.py --check`：`OK: Dailo/DesignSystem/DailoColor.swift`。
- `python3 .agent/tools/check_code.py .`：46 个 Swift 文件、2988 行；无 >300 行文件；无强解包、hex、TODO/FIXME、`try!`、`fatalError`、`as!`、`@unchecked Sendable`。

### 单测

- `bash .agent/scripts/test.sh`：未执行测试用例；xcodebuild 在启动测试 runner 时失败，日志为 `.agent/logs/test-20261113-121228.log`，错误是 `Pseudo Terminal Setup Error`。
- 尝试以 PTY 重跑时宿主直接拒绝 `openpty`：`Operation not permitted`。没有修改测试脚本、scheme 或 target 绕过此限制。

### 启动参数与截图

- `bash .agent/scripts/shoot.sh today`：成功，产物 `.agent/shots/today.png`。
- `bash .agent/scripts/shoot.sh edit --open-sheet=edit`：成功，产物 `.agent/shots/edit.png`。
- `bash .agent/scripts/shoot.sh new --open-sheet=new --demo-now=15:45`：成功，产物 `.agent/shots/new.png`；确认新建入口、空名称禁用保存及自定义冻结时间参数均可解析。

今日页像素抽样（截图 1206×2622）：

- 左侧 `x=20, y=H/2` 为 `(243,241,238)`，与目标 `(245,243,239)` 每通道差 `(2,2,1)`。
- 左上 `(249,241,234)`、右上 `(240,244,239)`，能看到桃色 / 绿色光晕。
- Hero 中央下沿外 8pt 为 `(234,232,229)`，同高度页面底色约 `(246,242,238)`，最深通道差 12，达到“不深于底色 12 以上”的边界要求。

## 截图自检结论

`today.png`：暖米白底色和两侧光晕已恢复；Hero 灰雾显著收紧；已完成行后缀已移除。标题、Hero、三段列表与悬浮 Tab 的层级和基准稿一致。系统状态栏时间由模拟器真实时钟控制，因此不是基准稿的 14:20；SF Symbols 的具体笔画也与 HTML 稿中的自绘线性图标略有差异。

`edit.png`：结构、6×2 图标网格、颜色环、重复胶囊、自定义星期、时间卡和黑色保存按钮与基准稿一致。按任务要求追加了基准截图中未展示的「删除事项」。原生 `.sheet` 会显示圆角顶部和背后 dimming，这与静态稿的全屏观感有轻微差异，但符合指定实现方式。

## 已知问题与后续接口

- 宿主环境不允许创建 PTY，单测本轮只能确认编译通过，无法给出运行用例数；需要 lead 在可用 PTY / 全权限环境执行 `.agent/scripts/test.sh`。
- SF Symbols 在当前 iOS 版本的 glyph 细节与 HTML 自绘图标不同；未引入额外矢量资源，保持系统符号和零第三方依赖。
- 通知重排、权限和删除后的 pending 通知清理由 M1b 实现；本轮 Store 的增删改与打卡接口已经集中，可作为调度触发点。
