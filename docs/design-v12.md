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
- 动画克制：移除个人主页头部与统计数字的入场动画（`dyV12Stagger` 已删除），只保留交互必需反馈。
- 均衡标题：`DYV12BalancedTitle` 居中、最多两行、最小缩放 0.9，避免孤字换行。
- 多层柔和阴影：`dyV12Card` 用两层柔和阴影替代描边；外层扩散 + 内层贴边。

## 全屏沉浸（DouDuo/DYFullscreenChrome.swift）
- `DYFullscreenChromeOverlay` 接管横屏全屏控制层，不再覆盖播放器手势层：单击由 `PlayerPage` 的 `onLandscapeSingleTap` 回传，双击/长按/横滑快进保持原逻辑。
- 顶部：退出全屏、作者标题、更多；底部玻璃控制台：评论、倍速、弹幕、静音、进度条与等宽时间。
- 进度条三套样式：胶囊 / 细线 / 分段；数据来自 `DDNowPlaying`，不新建播放器。
- 设置项：`dy_fullscreen_tap_hide_v1`、`dy_fullscreen_auto_hide_v1`、`dy_fullscreen_progress_style_v1`。
- 控制层按钮统一 44pt 触控高度，卡片 32pt 外圆角 + 16pt 内边距；外边距按安全区自适应：`max(insets.leading/trailing, 20)`，顶部/底部取 `max(insets, 12)`，小屏通过 `Spacer(minLength:)` 自动让位。

## 设置页
- 参考抖音官方设置页：单一深色分组清单样式，去掉三套样式切换与 `DYSettingsV12Style`。
- 顺序：通用 → 胶囊 → 进度与状态栏 → 清晰度 → 播放 → 全屏与沉浸 → 视频文案 → 弹幕 → 手势 → 推荐 → 私信 → 存储 → 关于。
- 文字型 52pt 行高、12pt 副标题、16pt 分组间距、16pt 品牌玫红开关；去掉彩色渐变图标块与多层背景光斑，降低滚动合成开销。
- 保留 `settings.fullscreen.tapHide`、`settings.fullscreen.autoHide`、`settings.fullscreen.progressStyle` 可访问性标识。

## 修复与同步
- 评论输入栏：输入框 44pt 高（iOS 26 中号输入框）、发送按钮固定 60×44 胶囊、功能键 40×44，外层 `fixedSize(vertical:)`，不再随键盘/多行输入框纵向拉伸。
- 「信息」→「消息」：顶栏页签、导航胶囊、极简模块菜单、辅助功能标签、频道映射全部同步。
- 个人主页：去掉头部入场 stagger 动画与统计数字动画；页签改为官方横向下划线样式并禁止换行，发布按钮改为 34pt 紧凑胶囊；`DYUserHeader` 页边距 20pt、模块内边距 16pt、头像 72pt + 4pt 同心边距；抖音号与 IP 分行展示，点击抖音号复制并给出 HUD 反馈。
- 视频页：横屏观看按钮从右上角移入右侧圆钮列，固定在点赞按钮正上方；概念模式列同步增加该行并动态重算列高。
- 长按菜单：顶部快捷卡 / 3 列方形网格 / 倍速胶囊与列表卡统一为低对比毛玻璃卡片，去掉逐格重阴影。
- 性能：全屏控制层隐藏时停掉 4Hz 进度 TimelineView；更多菜单弹出弹簧收敛为低回弹；设置页去掉多套背景渐变切换。

## 验证
- `python3 scripts/test_v12_visuals.py`（静态检查）
- `python3 scripts/test_v11_regressions.py`
- 受当前 Linux 环境限制，本轮未执行 Xcode 编译；需在 macOS / CI 上运行 `xcodegen generate` 后验证。
