# 视觉细节待修清单（来自 ui-audit + lead 像素复核）

状态：M1a 进行中，本清单在 M1a 产出截图上复测后再决定哪些仍成立。括号内是我（lead）用像素测量独立复核过的结论。

## 已用像素复核、确认成立

1. **[P1] 右上「+」按钮过大**：基准稿实测 40×39pt（`mockups/shots/today.png`，x 333.0 / y 75.0），实现 `DailoMetrics.plusButtonSize = 52`。改 40，符号 18。
2. **[P1] Hero 多一条分隔线**：基准稿 y 512–568（@2x）整段纯 `#161616`，进度条以下没有任何线；实现 `TodayHero` 在「下一件」上方画了 `white .10` 的 1pt 线。删掉。
3. **[P1] 列表行分隔线两侧内缩太多**：基准稿线自 x 26.0 到 366.5（卡片 20.5–372），即内缩 5.5pt；实现 = `groupHorizontal(6) + rowHorizontal(8) = 14pt`。线条应只内缩 ~6pt。
4. **[P1] 已完成标题的字号/字重被降级过头**：基准稿已完成行标题与待办行同为 15/600（只是颜色变 muted）；实现 `.done` 分支用 `DailoFont.body`（14.5/400）。只改颜色，不改字级字重。
5. **[P1] Hero 右上角是彩色 🔥 emoji**：基准稿用的是 emoji（红橙渐变）；实现用 SF Symbol `flame.fill` + peach 单色。改成 `Text("🔥")`。

## 待复测（有依据但未逐像素确认）

6. [P1] 行高 56 偏大，基准实测行内容 38 + 上下 8 = 54。
7. [P1] 卡片阴影比规范轻（阴影层没有 spread，参数偏软）。
8. [P2] 分区计数文档写 13px，基准稿实测更像 12px —— 需要定稿后再改，先不动。
9. [P2] 勾选完成时 Hero 数字应有 1.06 缩放回弹（文档 L171），未实现。
10. [P2] TabBar 用固定 `offset(y: 34)` 抵消安全区，无 Home Indicator 的机型（安全区 0）会掉出屏幕；应改用 `safeAreaInsets.bottom` 动态计算。
11. [P2] 颜色映射用字符串字典（`dailoTaskColor(named:)`），拼错静默回落 faint；改成 enum + 编译期检查。
12. [P2] 可访问性：Tab 按钮、+ 按钮、状态圆钮、补勾胶囊都没有 `accessibilityLabel`。

## 代码质量

13. `rowVertical` 定义了但没人用；`heroDividerHeight` 被列表分隔线复用（命名与用途不符）；TabBar 1pt 描边复用了 `glowOpacity`。拆成语义清晰的常量。
