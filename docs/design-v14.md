# v14 / build163 设计与实现记录

## 全屏与视频页
- 全屏入口回到右侧圆钮列最上方，仅视频类型显示，沿用 `.glass` 圆形底衬；保留原有 `douyin.video.landscape.enter`。
- `DYVideoLandscape` 增加 `enteredByRotation`：`PlayerPage` 监听设备旋转，横屏自动 `enter(byRotation: true)`，转回竖屏仅退出自动进入的全屏；手动点击全屏不联动设备方向。
- `PlayerGestureView` 增加 `allowsDoubleTap`；全屏关闭双击识别，单击立即 `togglePlay()` + 控制层显隐，双击评论区仅保留顶部按钮入口。
- 全屏进入/退出与外部 seek 时 `cancelSeekPreview()` 清空 `seeking / previewImage / seekDelta`，`handleExternalSeek` 与 `seekTo` 都将目标夹紧到 `[0, duration]`，并同步 `DDNowPlaying`。
- 统一暂停图标 `DYPlaybackCenterBadge`：固定画面中心、深色半透明圆底、白三角，暂停常驻、恢复淡出。

## 全屏控制层与菜单
- 控制层以窗口真实安全区兜底并叠加边距：左右 24pt、上 20pt、下 24pt；菜单面板按安全区限制高度与位置。
- 顶部倍速按钮展开 `DYFullscreenRateStrip`（0.5 / 0.75 / 1.0 / 1.25 / 1.5 / 2.0 / 3.0），选中高亮；全屏更多菜单隐藏倍速行。
- `DYFullscreenMoreLayer` 使用 `compact` 面板：四列小格、更矮顶部卡 / 行高、固定纯色底替代大面积实时模糊；全屏菜单过滤搜索 / 不感兴趣 / 沉浸 / 静音 / 发弹幕 / 倍速，保留复制文案 / 下载 / 铺满 / 听书 / 稍后再看 / 连播 / 设置，并新增定时关闭（15/30/60 分钟循环档）、循环播放、手动画中画。
- 全屏菜单打开期间通过 `DYFullscreenMenuState.blocksPaging` 锁定外层翻页。

## 视觉对齐
- `DYCircleRailColumn.Style.glass` 恢复右侧圆钮圆形底衬；右侧列右缘与底部进度条统一约 16–17pt 基准。
- `DYVideoFit.defaultFillWidth = false`，各处 `@AppStorage` 兜底同步常量，保留用户已有偏好值。
- `DYUserHeader` 四项统计四等分居中（数字 17pt 等宽加粗、标签 11pt 次级灰）；自己的主页与作者页共用。
- 个人主页 / 作者页 / 搜索页返回键统一 `DYToolbarCircleButton`；返回、关注、更多统一 44pt 点击高度与 34pt 可见高度。
- 搜索框 / 标签栏 / 筛选胶囊 / 双列结果统一 16pt 左右内边距；筛选胶囊每次出现与换词后从「全部」完整显示开始。
- 工具栏垂直定位补齐 `.dyVerticalPreferred()`。

## 动画与性能
- 全屏进出、控制层显隐、菜单展开与暂停图标统一短弹簧 / 渐隐曲线；尊重 `accessibilityReduceMotion`。
- 进度条 `TimelineView` 仅控制层可见时运行；全屏菜单紧凑布局；全屏面板用纯色底减少实时模糊；已启用 `CADisableMinimumFrameDurationOnPhone`。
- 定时任务、菜单状态与预览生成在离开页面时取消清理。

## 私信隐私
- 新增 `DYMessagingPrivacy` 与设置页「私信隐私」分组，三个开关默认关闭：
  - 单向已读回执：`markChatRead` 本机未读角标照常清零后跳过 `DYNativeIM.markRead` / 网页侧 `DYChatOpener.reportRead`，`DYNativeIM.markRead` 本身也有一道保险。
  - 屏蔽输入状态回报 / 禁用上传在线状态：通过 `DYChatOpener.applyPrivacy` 向网页私信页注入 `window.__ddPrivacy`，并在 `officialRuntimeJS` 中包装 `fetch` / `XMLHttpRequest`，按 URL / 请求体关键词拦截对应上报并输出 `DDPrivacy blocked ...` 日志；原生路径目前无输入状态 / 在线上报代码。
- 发送消息路径不拦截；开关切换后在下次打开会话时同步到网页层。
