# v13 真机反馈修复说明

## 全屏与横屏
- `DYFullscreenChromeOverlay` 整体收紧：顶部一行放退出、标题、评论、倍速、弹幕、静音、更多（34pt 胶囊，40pt 点击区）；底部只保留一张 16pt 圆角控制条，内含唯一一条胶囊进度条与等宽时间。
- `DYFullscreenProgressTrack` 支持按住拖动 seek：拖动时只通过 `DYFullscreenScrubState` 刷新控制层，不重排视频页面；松手通过 `.dyRequestSeek` 通知当前 `PlayerPage` 调 `seekTo` 并立即同步 `DDNowPlaying`。
- 控制层隐藏时暂停 4Hz 刷新；单击显隐与 4.2 秒自动隐藏互相取消 / 重排，打开更多菜单时不自动隐藏，关闭后重新计时。
- 全屏按钮移到画面右上角独立 34pt 圆钮（44pt 热区，`douyin.video.landscape.enter`），不再占用右侧按钮列。
- 全屏更多菜单为右上角内嵌面板 `DYFullscreenMoreLayer`，非全屏仍为自适应高度底部 sheet；`DYUpstreamMoreSheet` 固定「更多」标题与 28pt 关闭钮，内容可滚动。
- 全屏内点「设置」先调用 `videoLandscape.exit()`，等转屏落定后再弹设置，退出后回到正常方向。

## 视频页与模式
- `DYCircleRailColumn.Style.plain`：简洁 / 极简视频页右侧为无底图标列，与默认模式统一，不占槽位。
- `DYConceptRailLayout` 固定 4 行，移除全屏槽位与相关参数。

## 个人主页 / 工具栏 / 账号
- `DYUserHeader` 禁用隐式动画（`.transaction { $0.animation = nil }`），顶部统计数字不再有入场动画。
- `DYMineList` 的 `DYGrid` 增加 20pt 左右边距，与资料卡、页签、管理行对齐。
- 新增 `DYToolbarCircleButton` / `DYToolbarPillButton`：返回、更多、关注 / 已关注、「我的」管理 / 全选 / 完成 / 清空历史、消息页返回与更多均改为纯色圆钮或胶囊，不再使用系统蓝文字按钮。
- `DYAccountsScreen` 重做为紧凑底部 sheet：52pt 头像、当前账号玫红勾选、长按移除、添加账号行、退出当前账号行，按账号数计算 detent 高度，保留原确认弹窗与无障碍 ID。

## 菜单 / 设置 / 评论输入
- 倍速行标签 `.fixedSize` 防竖排；`speedText` 把 1 / 2 / 3 显示为 1.0 / 2.0 / 3.0。
- 设置界面模式 Picker 只显示文字；相关命名改为「按钮底衬」「右侧按钮列靠左」「底部导航栏颜色」「底部导航栏按钮」，分组标题「按钮列与导航」。
- 评论发送键始终占 60×44 槽位，通过 opacity + scaleEffect(0.9, trailing) 0.16s 过渡显隐，去掉阴影重绘。

## 清理与验证
- 移除旧 `DYFullscreenProgressStyle`、`progressStyleKey`、`DYV12BalancedTitle` 与未使用配色 token；清理全屏三套进度条样式设置项。
- 静态回归：`test_v12_visuals.py`、`test_v13_polish.py` 及既有测试同步更新。
- 构建号：3.1.0 (162)。
