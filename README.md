# Dailo

一个只在本机保存数据的每日事项提醒 App，支持多时间点提醒、打卡、连续天数统计和三种桌面小组件。

<img src=".agent/shots/today.png" width="235" alt="今天：2/5，下一件喝水"> <img src=".agent/shots/settings.png" width="235" alt="设置"> <img src=".agent/shots/widget-large.png" width="235" alt="大尺寸小组件预览">

## 构建与测试

需要 macOS、Xcode 26、iOS 18+。打开 `Dailo.xcodeproj`，选择共享 Scheme `Dailo` 和模拟器，运行即可。无第三方依赖。

```bash
bash .agent/scripts/build.sh
bash .agent/scripts/test.sh
python3 .agent/tools/check_code.py .
```

构建脚本使用 iPhone 17 模拟器（UDID 写在脚本中），产物在 `.agent/DerivedData`。测试需要宿主提供可用的 PTY；遇到 `Pseudo Terminal Setup Error` 表示测试尚未启动，需要在具备 PTY 权限的本机终端重跑。不要据此跳过失败断言或修改测试 Scheme。

截图与调试：

```bash
bash .agent/scripts/shoot.sh today
bash .agent/scripts/shoot.sh settings --tab=settings
bash .agent/scripts/shoot.sh widget-small --widget-preview=small
bash .agent/scripts/shoot.sh widget-medium --widget-preview=medium
bash .agent/scripts/shoot.sh widget-large --widget-preview=large
```

## 真机安装与每 7 天重签

1. 在 Xcode → Settings → Accounts 登录个人 Apple ID；连接并信任 iPhone，开启设备开发者模式。
2. 打开工程，在 **Dailo 与 DailoWidgets 两个 target** 的 Signing & Capabilities 中开启自动签名，选自己的个人 Team。
3. 把占位 Bundle ID 改为唯一前缀，例如 `com.yourname.dailo` 与 `com.yourname.dailo.widgets`，保持扩展 ID 是 App ID 的子前缀。同步检查测试 target 的标识。
4. 在两个 target 中重新勾选 App Groups，并在自己的 Apple ID / Team 下注册、选择同一个共享组。当前组是 `group.com.dailo.app`；若需改名，两个 entitlements 和 `WidgetStorage.appGroupIdentifier` 必须一起改。
5. 选择 iPhone，Run；首次安装按系统提示信任开发者。确认通知权限、到点提醒、小组件读写均可用。
6. 免费签名有效期为 **7 天**，每 7 天连接设备，使用相同 Team、Bundle ID 和 App Group 再 Run 一次。保留原 App 原位覆盖安装，先导出备份，不要卸载；小组件也需要重新签名。过期后 App 无法打开时，同样重新 Run。

个人免费 Team 的 App Group 能力需要在自己的账号和真机验证。若 Xcode 提示不支持该 capability，需要支持 App Groups 的开发者 Team 才能验证完整小组件功能。本仓库的模拟器构建不需要签名；真机安装与实际 7 天到期重签尚未验证。

## 数据与隐私

无账号、无服务器、不做多端同步。App Group **`group.com.dailo.app`** 的共享容器内保存：

| 文件 | 内容 |
| --- | --- |
| `store.json` | 事项、时间点、打卡、历史统计及 `schemaVersion` |
| `snapshot.json` | 小组件今日快照与 timeline 投影数据 |
| `settings.json` | `soundEnabled`、`badgeEnabled`、`dailySummaryEnabled`、`snoozeMinutes` |

模拟器可用 `xcrun simctl get_app_container booted com.dailo.app groups` 查共享容器。无法取得共享容器时会退回应用自身的 Documents；这种状态下扩展与 App 无法共享数据。演示模式单独使用 `store-demo.json`，不覆盖正常事项。

在设置页导出 `dailo-backup-YYYYMMDD.json`。JSON 为含 `schemaVersion` 的 `DailoData`；导入会先校验版本和记录，再二次确认覆盖全部事项、打卡与统计。备份不包含独立的通知设置。清空全部数据也需确认，会重排通知、清零角标并刷新小组件。损坏的存储文件会被备份为 `store.corrupt-时间戳.json`。

## 已知限制

- 普通提醒只排未来 7 天最近最多 **60 条**，更远或超预算的提醒随前台、打卡、编辑及系统后台刷新逐步补齐。大量事项时不能保证 App 长期不开仍能覆盖全部提醒。
- 开启每日总结后，另保留一条 `dailo.summary`；稍后提醒占普通提醒的预算，重排时保留原触发时间。总结里的剩余数在重排时更新，App 长期未运行时通知正文可能滞后。
- 小组件刷新受系统预算限制，无法保证秒级更新；进入 App 前台会比较文件时间与版本号并重载外部打卡。
- 通知声音、专注模式、角标权限和后台刷新受系统设置控制；首次未申请角标时，后来开启需要到系统设置允许。
- 以本地 **04:00** 为日界；归档从归档当天生效，保留之前历史。旧备份若没有归档日期，以首次读取或导入当天补齐，无法追溯真实归档时间。
- Assets 按工程约定暂不编译；语义颜色由生成器镜像，App 图标同时提供普通 PNG 资源与 Info.plist 图标声明。未验证 App Store 打包（项目用于个人安装）。

## 目录结构

| 路径 | 职责 |
| --- | --- |
| `Dailo/App` | 启动、前台同步、时钟驱动、自绘 Tab |
| `Dailo/Models` | 事项、设置、日期键与展示模型 |
| `Dailo/Store` | JSON 存储、回滚、备份校验、演示数据 |
| `Dailo/Scheduler` | 通知预算、动作、权限、后台刷新 |
| `Dailo/Streak` | 连续天数与最佳纪录 |
| `Dailo/Views` | 今天、事项、编辑、统计、设置 |
| `Dailo/DesignSystem` | 语义颜色、字号、尺寸、通用样式 |
| `Dailo/WidgetShared` / `DailoWidgets` | 三尺寸共享视图、timeline 与交互扩展 |
| `DailoTests` / `DailoUITests` | 单元测试、UI 冒烟测试 |
| `.agent/shots` / `.agent/report-m4.md` | 回归截图、验收证据与遗留项 |

## 与设计稿的已知差异

- 运行时颜色没有通过 `Assets.xcassets` 加载：`.agent/tools/gen_colors.py` 从同一份颜色 token（保留在 colorset 中）生成 `Dailo/DesignSystem/DailoColor.swift` 的 sRGB 字面量；AppIcon 使用 loose PNG + `CFBundleIconFiles`。构建环境中的 `actool` 曾因宿主权限失败，因此改为单一来源生成，颜色视觉可逐像素对齐设计稿。
- 演示数据使用 5 个事项；设计稿事项页画了 6 个，包含「拉伸」。今日页和小组件都按 5 个时间点绘制，为保持两个页面的 `2/5` 口径一致，演示数据采用相同的五事项集合。
- 通知最多前瞻 7 天、60 条，小组件刷新受系统预算限制，这是系统调度约束下的实现取舍；具体补齐方式和刷新边界见前文「已知限制」。
