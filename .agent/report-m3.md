# M3 实现报告

日期：2026-11-13

## 实现清单

### M2 审查遗留 W1–W5

- [x] W1：`TodayTaskRow` 的行容器使用 `.accessibilityElement(children: .contain)` 建立独立容器，row identifier 不再覆盖内部状态 `Button` 的 identifier；三条 UI 冒烟测试保持严格断言，没有改成 label 模糊匹配。
- [x] W2：统计“按事项”行包含 38×38 任务色图标块、任务级“连续 N 天”、黑色进度条和百分比。
- [x] W3：DemoData 为 6 个事项；新增“拉伸 / figure.flexibility / rose / 22:30 / 每天”；“喝水”为 09:00、15:30、21:00 三个时间点；最近 56 天历史数据覆盖暖灰、浅绿、中绿、深绿、黑色五档；今天 Widget 快照为 2/5、下一件 15:30 喝水；全局连续为 12 天。
- [x] W3 回归：补充 `testDemoHeatmapContainsAllFiveVisualLevels`，明确检查五档比例区间。原实现“少量完成”固定至少 2 项，不会进入 `< 0.3` 浅绿档，本轮已改为交替生成 1–2 项。
- [x] W4：热力图空格使用 Assets 的 `heatmapEmpty.colorset`，RGB 为 239/237/231；生成后的语义色为 `Color.dailoHeatmapEmpty`，视图无颜色字面量。
- [x] W5：Today `+` 的中文 accessibility label 为“添加事项”；四个 Tab 分别为“今天 / 事项 / 统计 / 设置”。

W1 修复后的精确 XCUI 查询如下：

```swift
app.buttons["today.status.晨间散步"]
app.otherElements["today.row.喝水"]
app.otherElements["today.row.晨间散步"]
```

对应测试用例：

- `SmokeTests/testCheckInUpdatesHero()`：查询 `today.status.晨间散步`，验证 Hero 由 0/1 变 1/1、连续由 0 变 1。
- `SmokeTests/testCreateTaskAppearsInList()`：保存后查询 `today.row.喝水`。
- `SmokeTests/testDeleteTaskFromEditor()`：长按 `today.row.晨间散步` 进入编辑，删除后验证该 row 消失。

### Widget target 与共享层

- [x] 新增 `DailoWidgets` extension target，bundle id `com.dailo.app.widgets`，`APPLICATION_EXTENSION_API_ONLY = YES`，extension point 为 `com.apple.widgetkit-extension`。
- [x] App 与 extension entitlements 均声明 `group.com.dailo.app`。
- [x] App target 显式依赖并嵌入 `DailoWidgets.appex`。
- [x] `Dailo/WidgetShared` 同时编入 App 与 extension；共享层包含快照、展示模型、Timeline 纯函数、文件存储、打卡服务、刷新器和三尺寸 SwiftUI 视图。
- [x] extension target 复用 `Models`、`DesignSystem`、`Streak`，未引入 App-only 页面或 Store。

### 三尺寸视图与预览

- [x] Small：今天进度、剩余件数、下一件。
- [x] Medium：标题、两条待办、进度/连续、可点打卡圈、剩余/下一件页脚。
- [x] Large：日期、今天、五条代表待办、进度、可点打卡圈、连续/下一件页脚。
- [x] 已完成圈为黑底白勾；extension 中未完成圈使用 `Button(intent:)` + `.buttonStyle(.plain)`。
- [x] 三尺寸都有“今天没有安排 / 点开 Dailo 添加”空态。
- [x] 使用 `.containerBackground(for: .widget)`，并统一 `widgetURL(dailo://today)`。
- [x] `--widget-preview=small|medium|large` 使用原视图和 158×158、338×158、338×354 pt 固定 frame、26pt 连续圆角。

### snapshot、Timeline、交互打卡与同步

- [x] `snapshot.json` 包含生成时间、DateKey、总数、完成数、剩余、连续、下一件和最多 5 条按时间排序的展示项；另外保存 48 小时投影所需的 timeline items。
- [x] `WidgetTimelineBuilder` 以当前时刻为首 entry，为未来 48 小时内每个时间点的前 1 分钟建 entry，升序且最多 60 条；每条重新投影 `isDone / isNext / isMissed`。
- [x] provider 返回 `.atEnd` Timeline；无法读取快照时使用空快照。
- [x] `CheckInIntent` 解析 task/slot ID，调用 `WidgetActionService`；服务用 `NSFileCoordinator` 包围 store 的读改写，校验 task/slot 与重复打卡，追加 `source == .widget`，version +1，原子写 store 和 snapshot，再 reload timeline。
- [x] App 侧所有 snapshot 写入与 timeline reload 集中在 `WidgetRefresher`；Store save、启动、前台、日界刷新都会进入该路径。
- [x] App 前台外部变更检测同时比较 mtime 与持久化 version。本轮新增 `testExternalVersionChangeReloadsWhenModificationDateIsUnchanged`，覆盖时间戳不变但 version 改变的情况。

### 深链

- [x] App Info 注册 `dailo` scheme。
- [x] `dailo://today` 选择 Today Tab；未知 scheme/host 忽略。
- [x] 非打卡区域通过 `widgetURL` 打开 App。

## 单测覆盖

`DailoTests/WidgetSharedTests.swift` 覆盖：

1. 48 小时 Timeline 条目数、顺序、窗口上限和每条 `isDone/isNext/isMissed` 投影。
2. 空快照的共享 WidgetModel 空态。
3. Widget 打卡成功、重复返回 false、不存在 slot 返回 false、写入来源为 `.widget`，并生成 snapshot。
4. WidgetSnapshot Codable round-trip。
5. items 最多 5 条且按时间升序。

此外新增 Demo 五档热力图测试与 Store 外部 version 变化测试。

## 主要文件

工程与 extension：

- `Dailo.xcodeproj/project.pbxproj`
- `Dailo.xcodeproj/xcshareddata/xcschemes/Dailo.xcscheme`
- `Dailo/Dailo.entitlements`
- `DailoWidgets/DailoWidgets.entitlements`
- `DailoWidgets/Info.plist`
- `DailoWidgets/DailoWidgetBundle.swift`
- `DailoWidgets/DailoWidget.swift`
- `DailoWidgets/CheckInIntent.swift`

共享实现：

- `Dailo/WidgetShared/WidgetSnapshot.swift`
- `Dailo/WidgetShared/WidgetSnapshotBuilder.swift`
- `Dailo/WidgetShared/WidgetTimelineBuilder.swift`
- `Dailo/WidgetShared/WidgetActionService.swift`
- `Dailo/WidgetShared/WidgetStorage.swift`
- `Dailo/WidgetShared/WidgetRefresher.swift`
- `Dailo/WidgetShared/WidgetComponents.swift`
- `Dailo/WidgetShared/SmallWidgetView.swift`
- `Dailo/WidgetShared/MediumWidgetView.swift`
- `Dailo/WidgetShared/LargeWidgetView.swift`
- `Dailo/Views/Shared/WidgetPreviewView.swift`

集成、遗留修复与测试：

- `Dailo/App/DailoApp.swift`
- `Dailo/App/RootView.swift`
- `Dailo/Store/Store.swift`
- `Dailo/Store/DemoData.swift`
- `Dailo/DesignSystem/DailoMetrics.swift`
- `Dailo/Views/Today/TodayTaskRow.swift`
- `Dailo/Views/Today/TodayView.swift`
- `Dailo/Views/Shared/FloatingTabBar.swift`
- `Dailo/Views/Stats/HeatmapCard.swift`
- `Dailo/Views/Stats/TaskRatesCard.swift`
- `DailoTests/WidgetSharedTests.swift`
- `DailoTests/StatsCalculatorTests.swift`
- `DailoTests/StoreTests.swift`
- `DailoUITests/SmokeTests.swift`

## 验收命令与真实结果

### 构建与静态检查

- `bash .agent/scripts/build.sh`：`BUILD OK`，脚本没有输出 warning。
- `python3 .agent/tools/check_code.py .`：87 个 Swift 文件、6503 行；超过 300 行文件 0；强解包、hex、TODO/FIXME、`try!`、`fatalError`、`as!`、`@unchecked Sendable` 全部为 0。
- `xcodebuild -list -project Dailo.xcodeproj`：targets 为 `Dailo / DailoTests / DailoUITests / DailoWidgets`；schemes 为 `Dailo / DailoWidgets`。
- `xcodebuild ... build-for-testing CODE_SIGNING_ALLOWED=NO`：exit 0，`** TEST BUILD SUCCEEDED **`。日志：`.agent/logs/build-for-testing-m3.log`。
- build-for-testing 日志中的 warning 是 Xcode 拷贝已签名 XCTest 系统 framework 时的 `not stripping binary because it is signed`；App 的交付构建脚本无 warning。

### 测试执行

- `bash .agent/scripts/test.sh`：exit 65，未开始执行任何 XCTest/XCUITest。
- 真实失败是宿主权限：`Pseudo Terminal Setup Error`、`Operation not permitted`，runner 无法安装或启动。
- 日志：`.agent/logs/test-20261113-150537.log`。
- 没有修改测试 target、scheme 或脚本绕过限制，也没有声称测试已通过。

### Extension 安装证据

- App 产物内存在 `Dailo.app/PlugIns/DailoWidgets.appex/Info.plist`，其 `CFBundleIdentifier = com.dailo.app.widgets`。
- 另做一次允许模拟器本地签名的构建并安装；`simctl listapps` 中宿主 `com.dailo.app` 的 `GroupContainers` 出现 `group.com.dailo.app`。
- 模拟器 `chronod` 安装日志明确输出：`Added extensions: [<WidgetExtension - identifier: com.dailo.app::com.dailo.app.widgets ...>]`。
- 本机 `xcrun simctl listapps booted | grep -i dailo` 只枚举宿主 App，没有把 appex 作为独立 app 行列出；因此没有伪造任务书要求的 grep 输出，留给 lead 在全权限环境复查。

### 深链验证

- 从 Stats 启动后执行 `xcrun simctl openurl ... dailo://today`，系统显示首次外部 scheme 的“在 Dailo 中打开？”确认框。
- 当前环境无法自动点击系统确认框，所以最终 Tab 切换需 lead 手动点“打开”复查；handler 和 URL scheme 已编译进 App。

## 截图与自检

全部截图为 iPhone 17 模拟器 1206×2622（3x）；基准稿为 786×1704（2x）。

- Today 回归：`.agent/shots/today.png`
- Stats 回归：`.agent/shots/stats.png`
- Small：`.agent/shots/widget-small.png`
- Medium：`.agent/shots/widget-medium.png`
- Large：`.agent/shots/widget-large.png`

实际运行的命令：

```bash
bash .agent/scripts/shoot.sh today
bash .agent/scripts/shoot.sh stats --tab=stats
bash .agent/scripts/shoot.sh widget-small --widget-preview=small
bash .agent/scripts/shoot.sh widget-medium --widget-preview=medium
bash .agent/scripts/shoot.sh widget-large --widget-preview=large
```

逐张查看结论：

- Stats 热力图实际出现暖灰、三档 mint 和黑色共五级；“按事项”可见吃维生素、写日报、午后散步、喝水等至少四项非零完成率，图标、连续天数、黑色进度条、百分比齐全。
- Small 的 2/5、还剩 3 件、下一件 15:30 喝水与稿子一致；固定 frame 实测宽度为 158pt。
- Medium 的两条待办为 15:30 喝水、20:00 健身，页脚和 2/5/12 天与稿子一致；固定 frame 为 338×158pt。
- Large 为 07:30、09:00、15:30、20:00、22:30 五行，完成态、图标色、2/5、连续 12 天和下一件与稿子一致；固定 frame 为 338×354pt。
- Widget 字号层级、26pt 连续圆角、白色半透明卡和间距接近稿子。预览页按任务要求只展示卡片，不复刻桌面图标墙；模拟器缺少可用 emoji 字体时火焰使用既有 peach `flame.fill` 回退。
- Today 布局、Hero、分组卡和浮动 Tab 无回归。由于 W3 把喝水扩为三个独立时间点，App Hero 按“时间点”口径显示 2/8；Widget 使用每任务代表项并限制 5 条，显示任务书要求的 2/5。该差异来自已确认的“每个时间点单独打卡”语义。

## 需要 lead 用全权限复跑

1. 三条 UI 冒烟：

   ```bash
   xcodebuild test \
     -project Dailo.xcodeproj \
     -scheme Dailo \
     -destination 'platform=iOS Simulator,id=DF60D454-BCAB-4208-B7CE-E3E517BF74AE' \
     -derivedDataPath .agent/DerivedData \
     -only-testing:DailoUITests \
     CODE_SIGNING_ALLOWED=NO
   ```

   预期必须看到上述三个 `SmokeTests` 用例各自 `passed`；重点确认 `app.buttons["today.status.晨间散步"]` 与两个 `app.otherElements["today.row.…"]` 精确命中。

2. 安装后执行 `xcrun simctl listapps booted | grep -i dailo`，并在 Widget Gallery 确认 Dailo 三尺寸可添加。
3. 在真实桌面 Widget 点中/大尺寸未完成圆，确认 snapshot/store 同步、App 前台重新加载、圆立即变完成态。
4. 首次深链系统弹窗点“打开”，确认从 Stats/其他 Tab 回到 Today；未知 URL 不改变当前 Tab。

## 已知限制

- 当前宿主 PTY 权限阻止所有 XCTest/XCUITest 真正启动；只有 build-for-testing 证据，三条冒烟绿灯必须由 lead 取得。
- `simctl listapps` 在当前 Simulator runtime 不把 Widget appex 单列；已取得 chronod 注册日志，但仍需 lead 按任务书指定命令复查。
- 真机桌面添加 Widget、交互按钮、免费开发团队 App Group capability 和刷新预算无法用当前脚本完整验证。
- App Today 的 2/8 与 Widget 的 2/5 是“多时间点逐个打卡”和“五条任务代表项”两种展示口径；如果产品要求 App Hero 也固定按任务计数，需要单独调整 M2 的 Today 口径，不能仅伪造 DemoData。

未修改 `docs/`、`mockups/`、`.agent/scripts/`、`.agent/tools/`；未执行 git commit。
