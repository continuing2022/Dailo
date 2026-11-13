# M3 续跑说明（上一轮被用量上限打断）

上一轮 codex 在 M3 中途被 ChatGPT 用量上限中断（exit 1，报 `You've hit your usage limit`），没有写 `.agent/report-m3.md`。工作区当前状态已由 lead 提交为 `f24f0b9`，`bash .agent/scripts/build.sh` 是 `BUILD OK`。

你这一轮的任务：**读完整任务书 `.agent/prompts/05-m3.md`，把 M3 全部做完**，包括：

1. §0.4 的 W1–W5 五条必修（W1 是 P0：XCUITest 三条必须真的能跑通——注意你所在的环境没有伪终端，跑不了 `xcodebuild test`，那就至少保证 `build-for-testing` 通过、并把「三条冒烟通过标识符修正后应如何查询」在报告里写清楚；lead 会用全权限复跑三条）。
2. §1 起的 widget target 与三尺寸视图、`--widget-preview` 预览、AppIntent 点圆打卡、snapshot/Timeline、深链。
3. 交付前自己跑：`bash .agent/scripts/build.sh`、`python3 .agent/tools/check_code.py .`、三组截图（today 回归 / `--tab=stats` 回归 / `--widget-preview=small|medium|large`），并**自己看图**与 `mockups/shots/` 比对。
4. 写 `.agent/report-m3.md`（改了什么 / 验收证据 / 遗留问题 / 哪些需要 lead 用全权限跑）。

先做一次现状盘点：`git status`、`ls DailoWidgets Dailo/WidgetShared`、`grep -n DailoWidgets Dailo.xcodeproj/project.pbxproj | head`，判断上一轮已经做到哪一步，不要推倒重来。
