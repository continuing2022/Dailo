# M5：设置页对齐与收尾文档

日期：2026-11-13。仅修改三个设置页视图文件、`.gitignore`、`README.md` 及本报告；保留工作区已有改动，没有重构或调整统计页、通知调度、存储与备份实现。

## S1：设置页文案与结构

对照 [settings 设计稿](../mockups/shots/settings.png)，已重拍并打开检查 [settings 实拍](shots/settings.png)。四组依次为「提醒 / 数据 / 关于 / 危险操作」，清空行完整显示在 Tab 上方。

| 要求 | 改了什么 | 文件/截图证据 |
| --- | --- | --- |
| 分区标题 | 「通知」改为「提醒」。 | `Dailo/Views/Settings/SettingsNotifications.swift:11`；实拍第一组标题。 |
| 通知权限行 | 保留左侧铃铛图标块与标题；右侧分为「状态点 + 状态文案」和「去设置 ›」两组，组内间距 5pt、组间 11pt。三态分别为绿点/已允许、黄点/已拒绝、灰点/未请求。绿点复用 `dailoSuccess`，sRGB 对应 `#3E9E6E`。 | `SettingsNotifications.swift:13`、`:60`、`:68`；实拍为真实灰点「未请求」，没有伪造授权状态。已允许/已拒绝分支经源码核对，本轮未另做权限交互实测。 |
| 角标标题 | 「角标数字」改为「App 图标角标」。 | `SettingsNotifications.swift:32`；实拍提醒组第三行。 |
| 每日总结 | 标题仅「每日总结」；`21:00` 用独立浅灰文字列，开关保持最右。 | `SettingsNotifications.swift:34`、`:76`；`Dailo/Views/Settings/SettingsComponents.swift:26`、`:45`；实拍提醒组第四行。 |
| 数据组 | 「导出 JSON」；「导入备份」，右侧为浅灰「可选」和箭头。 | `Dailo/Views/Settings/SettingsView.swift:29`；实拍第二组。 |
| 关于组 | 保留「版本 1.0 (1)」；原品牌与开源说明整行替换为「数据存储 / 仅本机」。 | `SettingsView.swift:41`；实拍第三组。 |

位置按逻辑 pt 核对：设计稿为 786×1704px（393×852pt，2×），实拍为 1206×2622px（402×874pt，3×）。稿子的卡片左边为 40px（20pt），行内图标左边为 70px（35pt），图标块 56px（28pt），实现继续使用相应的 20pt 页面边距、15pt 行内边距、28pt 图标。`21:00` 对照稿子中间的独立时间列呈现，未并入标题或开关标签。

功能保留：`SettingsNotifications.update` 仍先调用 `settingsStore.update` 原子落盘，再调用 `coordinator.settingsDidChange()` 重排通知；各开关的 Binding、角标权限引导和稍后提醒菜单动作均保留。`SettingsView` 的导出、导入、覆盖确认与清空方法没有修改。本轮为视图与文档修改，未新增测试或重跑完整 XCTest；不将源码核对表述为交互测试通过。

## S2：忽略构建缓存

在 [`.gitignore`](../.gitignore) 第 8 行加入 `.agent/ModuleCache/`。

- `git check-ignore .agent/ModuleCache/` 输出 `.agent/ModuleCache/`。
- `git status --short -- .agent/ModuleCache/` 无输出，缓存目录不再列为未跟踪内容。

## S3：README 已知设计差异

在 [README](../README.md) 末尾新增「与设计稿的已知差异」（第 78 行），包含三条说明：

1. 颜色由 `.agent/tools/gen_colors.py` 从同一份 colorset token 生成 `Dailo/DesignSystem/DailoColor.swift` 的 sRGB 字面量，AppIcon 使用 loose PNG 与 `CFBundleIconFiles`；说明 `actool` 曾因宿主权限失败而采用这一方式，以及相同 token 的颜色可逐像素对齐。`python3 .agent/tools/gen_colors.py --check` 输出 `OK: Dailo/DesignSystem/DailoColor.swift`，确认生成文件与来源一致。
2. 演示数据采用五事项，说明设计稿事项页的第六项「拉伸」与今日页、小组件五时间点之间的口径取舍，保持 `2/5` 一致。
3. 确认前文「已知限制」已有通知前瞻 7 天/60 条和小组件刷新预算说明；新节仅简述并引用前文，没有重复展开限制清单。

## S4：交付验证

| 命令 | 结果 | 证据 |
| --- | --- | --- |
| `bash .agent/scripts/build.sh` | exit 0；`BUILD OK`；无 warning。 | [build-m5.log](logs/build-m5.log) |
| `python3 .agent/tools/check_code.py .` | exit 0；98 个 Swift 文件、7392 行；超 300 行文件 0，其余七项违规全部 0。 | [check-code-m5.log](logs/check-code-m5.log) |
| `bash .agent/scripts/shoot.sh settings --tab=settings` | exit 0；已打开图片确认上述六项及四组结构。 | [截图](shots/settings.png)、[日志](logs/shoot-settings-m5.log) |
| `bash .agent/scripts/shoot.sh stats --tab=stats` | exit 0；已打开图片确认最后「健身 / 连续 5 天 / 29%」行与白卡底部完整可见，未被 Tab 遮挡。 | [截图](shots/stats.png)、[日志](logs/shoot-stats-m5.log) |

## 仍有的设计偏差

- 实拍使用 iPhone 17 的真实系统状态栏与安全区，屏幕为 402×874pt；稿子为 393×852pt，顶部纵向位置、卡片宽度以及系统 SF Symbols/开关外观仍有差异。未调整已通过的全局尺寸、Tab 与系统控件。
- 当前真实权限为「未请求」，角标与每日总结默认关闭；稿子展示「已允许」及开启状态。保留真实状态与落盘行为。任务书要求的「去设置 ›」入口也继续显示。
- 「提醒声音」继续使用已有功能开关，稿子此处是「默认 · 叮咚」；危险操作保留原「清空全部数据」，稿子是「清空所有数据」。两项均不在本轮六处文案调整范围内，保持已通过部分。
- 统计页保留现有紧凑布局及实际演示数据计算出的热力、连续天数和百分比，与稿子的展示值仍有区别；本轮仅重拍并确认无遮挡。
- README 新节列明的颜色资源路径、五事项演示口径与系统调度限制继续保留。
