# 专注番茄钟 FocusTimer

一款运行在 HarmonyOS 上的番茄工作法计时器。界面干净、操作简单：选好时长，点开始，把注意力留给眼前这一件事，剩下的交给番茄钟。

## 功能介绍

- **双模式计时**：25 分钟专注 / 5 分钟休息两种模式，一键切换；一轮专注结束自动切到休息，休息结束自动切回专注。
- **完整计时控制**：开始、暂停、重置齐全；圆形进度环实时显示本轮剩余时间，中央大字倒计时一目了然。
- **专注时长可调**：专注时长提供 15 / 25 / 45 分钟三档，无论是快速冲刺还是长时深潜都能找到合适的节奏。
- **今日番茄统计**：每完成一轮专注，今日番茄数自动 +1；数据通过 Preferences 持久化，关掉应用再打开也不会丢，跨天自动清零重新计数。
- **选择会被记住**：上次选定的专注时长会自动保存，下次打开直接沿用。

## 使用方法

1. 在顶部切换「专注」或「休息」模式（默认专注）。
2. 在专注模式下，可从 15 / 25 / 45 分钟三档中选择本轮时长。
3. 点击「开始」启动倒计时；需要中途停下时点「暂停」，想重来点「重置」。
4. 专注倒计时归零后，今日番茄数 +1，并自动切换到 5 分钟休息模式，点「开始」即可开始休息。
5. 页面底部的「今日已完成 N 个番茄」会实时更新你的当日成果。

## 项目结构

```
focus-timer/
├── AppScope/                        # 应用级配置与资源
│   ├── app.json5                    # 应用包名、版本、图标与名称
│   └── resources/base/
│       ├── element/string.json      # 应用名称字符串
│       └── media/                   # 应用图标（占位说明，构建前放入 app_icon.png）
├── entry/                           # 入口模块
│   ├── build-profile.json5          # 模块构建配置
│   ├── hvigorfile.ts                # 模块级构建脚本
│   ├── oh-package.json5             # 模块包描述
│   └── src/main/
│       ├── module.json5             # 模块与 Ability 声明
│       ├── ets/
│       │   ├── entryability/EntryAbility.ets   # 应用入口 Ability
│       │   └── pages/Index.ets                 # 主页面（计时逻辑与 UI）
│       └── resources/base/
│           ├── element/             # 字符串、颜色、尺寸资源
│           ├── media/               # 模块级媒体资源（占位说明）
│           └── profile/main_pages.json         # 页面路由表
├── build-profile.json5              # 工程级构建配置
├── hvigorfile.ts                    # 工程级构建脚本
└── oh-package.json5                 # 工程包描述
```

## 技术说明

- **开发语言与框架**：ArkTS + ArkUI 声明式 UI，Stage 模型，基于 `@Entry` / `@Component` / `@State` 实现状态驱动界面。
- **计时实现**：使用 `setInterval` 每秒递减剩余时间，页面销毁时在 `aboutToDisappear` 中清理定时器，避免资源泄漏；进度环使用 ArkUI 的 `Progress` 环形类型（`ProgressType.Ring`），进度随剩余秒数实时刷新。
- **数据持久化**：使用 `@kit.ArkData` 的 Preferences 存储今日完成数、计数日期与专注时长偏好；读取时按日期判断是否跨天，跨天自动归零。
- **资源规范**：界面文案、颜色、字号全部抽到 `resources/base/element` 下的 string / color / float 资源文件中，代码中通过 `$r('app.xxx')` 引用，便于统一调整主题与后续多语言扩展。
- **运行环境**：HarmonyOS 5.0.0（API 12）及以上，支持手机与平板。

## 构建与运行

1. 使用 DevEco Studio 打开本工程根目录。
2. 将一张 PNG 图标命名为 `app_icon.png`，放入 `AppScope/resources/base/media/`（仓库中为占位说明文件）。
3. 配置好签名后，选择 `entry` 模块运行到真机或模拟器即可。

## 版本

- v1.0.0：首个版本，实现双模式计时、三档时长、今日番茄统计与 Preferences 持久化。
