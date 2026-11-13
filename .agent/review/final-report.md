# Dailo v1 最终验收报告（lead）

日期：2026-11-13。范围：M0–M5（codex 实现 + lead 逐里程碑审查）。

## 门禁（最后一轮，全部由 lead 亲跑）

| 命令 | 结果 |
| --- | --- |
| `bash .agent/scripts/build.sh` | `BUILD OK`，无 warning |
| `python3 .agent/tools/check_code.py .` | 98 文件 / 7392 行 / 0 违规（>300 行文件 0、强解包 0、hex 0、TODO 0） |
| `bash .agent/scripts/test.sh` | `TEST OK — 单元 75 个 + UI 3 个 = 78 个用例，失败 0` |
| `bash .agent/scripts/verify-notifications.sh 20x5` | `NOTIFICATIONS OK`（60 条、升序、id 唯一、不超 7 天） |
| `bash .agent/scripts/verify-delete-clears-notifications.sh` | `DELETE-CLEARS OK`（删 2→0、归档 2→0、清空后 0） |

## 截图（`.agent/shots/`，iPhone 17 / iOS 26.3）

`today.png`、`tasks.png`、`stats.png`、`settings.png`、`edit.png`、`new.png`、`widget-{small,medium,large}.png`。
今日页与 `mockups/shots/today.png` 逐元素对齐（2/5、上午 2/2、下午 1/2、晚上 0/1、补勾胶囊、下一件高亮、悬浮 Tab）；
设置页四组文案与稿子一致；小组件尺寸 337×353 / 337×157 / 157×157pt（规格 338×354 / 338×158 / 158×158）。

## §14 十条

9 条已验通过，1 条「模拟器无法验」（第 9 条：桌面小组件点圆后 App 数字同步，需要真机桌面点按）。
明细与证据见 `.agent/review/acceptance.md`。

## 已知偏差（已写进 README「与设计稿的已知差异」）

1. 颜色未走 `Assets.xcassets`：`gen_colors.py` 从同一 token 生成 sRGB 字面量，AppIcon 用 loose PNG + `CFBundleIconFiles`（`actool` 曾受宿主权限限制）。
2. 演示数据 5 个事项（稿子事项页画了 6 个），为保持今日页/小组件 `2/5` 口径一致。
3. 设置页「提醒声音」用开关（稿子是值行「默认 · 叮咚」）；「清空全部数据」与稿子「清空所有数据」措辞不同。
4. 统计页热力图配色按真实打卡比例计算（尾段全勾日显示为黑），与稿子的示意分布不同。
5. 真机安装、7 天重签、小组件桌面点按未实测（模拟器无法覆盖）。

## 过程要点

- 每轮都跑门禁 + 读图比对 + 代码走查，问题汇总成 W/V/F/S 编号修复单回灌 codex；累计修复 20+ 项（底色被 TabView 覆盖、a11y id 覆盖导致 3 条 UI 测试全红、snooze 重排重置计时、🔥 emoji 缺失、加号 52→40、Hero 多余分隔线等）。
- 中途 codex 触发账号用量上限 + auth 副本互吊销，恢复方式记录在 `.agent/run-codex.sh`（每次运行前同步 `~/.codex/auth.json`）。
