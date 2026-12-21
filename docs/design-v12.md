# v12 前端视觉与 Apple SwiftUI 布局说明

本轮按 Apple SwiftUI 的自适应布局原则重构视觉，不写死设备尺寸和像素坐标。

## 设计令牌（DouDuo/DYDesignV12.swift）
参考用户提供的 iOS 26 / iOS 18 官方组件尺寸图与 402×874 最新画布；布局仍按 size class / 安全区自适应，不写死机型。
- 同心圆角：外层 32pt = 内层 16pt + 模块内边距 16pt；菜单图标块 16pt 嵌在 20pt 卡片里（内边距 4pt）。
- 间距：4pt 网格，常用档位 4 / 8 / 12 / 16 / 20 / 24 / 28 / 32；页边距 20、模块内边距 16、元素间距 12、模块外间距 16。
- 按钮：小 28 / 中 34 / 触控下限 44 / 大 50，高度按 4 的倍数。
- 输入框：小 32 / 中 44 / 大 56；评论输入框与发送按钮统一 44pt 高。
- 标签：小 16 / 中 28 / 大 40；图标：小 16 / 常规 28 / 大 56。
- 列表行高：iOS 26 标准 52pt，兼容紧凑 44pt；底部导航 95pt（交互 62 + 底距 21 + 指示器 34）。
- 数字等宽：所有统计数字、时间、倍速、评论数统一使用 `.monospacedDigit()`。
- 错开淡入：`dyV12Stagger` 按索引 0.055s 依次淡入并轻微上移，用于个人主页头部。
- 均衡标题：`DYV12BalancedTitle` 居中、最多两行、最小缩放 0.9，避免孤字换行。
- 多层柔和阴影：`dyV12Card` 用两层柔和阴影替代描边；外层扩散 + 内层贴边。

## 全屏沉浸（DouDuo/DYFullscreenChrome.swift）
- `DYFullscreenChromeOverlay` 接管横屏全屏控制层，不再覆盖播放器手势层：单击由 `PlayerPage` 的 `onLandscapeSingleTap` 回传，双击/长按/横滑快进保持原逻辑。
- 顶部：退出全屏、作者标题、更多；底部玻璃控制台：评论、倍速、弹幕、静音、进度条与等宽时间。
- 进度条三套样式：胶囊 / 细线 / 分段；数据来自 `DDNowPlaying`，不新建播放器。
- 设置项：`dy_fullscreen_tap_hide_v1`、`dy_fullscreen_auto_hide_v1`、`dy_fullscreen_progress_style_v1`。
- 控制层按钮统一 44pt 触控高度，卡片 32pt 外圆角 + 16pt 内边距；外边距按安全区自适应：`max(insets.leading/trailing, 20)`，顶部/底部取 `max(insets, 12)`，小屏通过 `Spacer(minLength:)` 自动让位。

## 设置页
- 三套样式 `DYSettingsV12Style`：玻璃卡片 / 极简清单 / 仪表盘，通过 `dy_settings_style_v1` 保存，即时切换列表样式、行高、分组间距与背景。
- 新顺序：外观与排序 → 界面 / 胶囊 / 状态栏 / 清晰度 / 播放 → 全屏与沉浸 → 视频文案 → 弹幕 / 手势 / 推荐 / 私信 / 存储 / 关于。
- 组件尺寸：设置行图标 28pt、页头图标 56pt、分组间距 16pt、紧凑行高 44pt / 标准行高 52pt。
- 新增 `settings.style`、`settings.fullscreen.tapHide`、`settings.fullscreen.autoHide`、`settings.fullscreen.progressStyle` 可访问性标识。

## 修复与同步
- 评论输入栏：输入框 44pt 高（iOS 26 中号输入框）、发送按钮固定 60×44 胶囊、功能键 40×44，外层 `fixedSize(vertical:)`，不再随键盘/多行输入框纵向拉伸。
- 「信息」→「消息」：顶栏页签、导航胶囊、极简模块菜单、辅助功能标签、频道映射全部同步。
- 个人主页：`DYUserHeader` 共用卡片样式，页边距 20pt、模块内边距 16pt、头像 72pt + 4pt 同心边距、统计等宽、简介完整展开；我的作品页签改胶囊分段；作品网格 6pt 间距 + 14pt 同心圆角。

## 验证
- `python3 scripts/test_v12_visuals.py`（静态检查）
- `python3 scripts/test_v11_regressions.py`
- 受当前 Linux 环境限制，本轮未执行 Xcode 编译；需在 macOS / CI 上运行 `xcodegen generate` 后验证。
