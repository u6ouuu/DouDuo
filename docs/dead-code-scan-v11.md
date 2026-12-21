# 死代码静态扫描报告（v11）

扫描时间：2026-12-21。范围：`DouDuo/DouDuo` 下全部 Swift 源码（177 个文件，约 6.95 万行），并交叉检查 `scripts/`、`docs/`、`DouDuoTests/`、`DouDuoUITests/` 与 Xcode 工程引用。静态扫描只表示「源码里没有引用」，不能替代真机编译和运行验证。

## 第一批：已清理（低风险）

| 位置 | 内容 | 依据 |
| --- | --- | --- |
| `DouDuo/DYFirstFrame.swift` | 整个文件（52 行） | `DYFirstFrame` 在全仓只有声明，没有调用；首帧缓存已不再使用 |
| `DouDuo/DYVideoMoreMenu.swift` | 整个文件（24 行） | `DYVideoMoreMenu` 无任何引用，旧菜单已被长按菜单 / 胶囊取代 |
| `DouDuo/DYPagerWindow.swift` | `DYPagerWindow` 枚举、`DYPagerStack` 内未使用的 `centerID` / `shiftToken` / `shiftDelay` | 分页器已改为内部维护滚动状态，枚举和旧字段无引用；`DYPagerPlaceholder` / `DYPagerStack` 保留（仍在用） |
| `DouDuo/DYLiveLandscape.swift` | `DYOrientationLockMenu` | v11 移除长按菜单的锁横屏后无引用；全局横屏开关已在设置页 |
| `DouDuo/DouyinFeedView.swift` | `DYClassicVideoPage.moreMenu(_:)` | v11 移除旧「更多」入口后无引用 |
| `DouDuo/DouyinExtras.swift` | `DYListPlaybackPage.userScrolling` / `scrollEndTask` | v11 把滚动状态下沉到 `DYFeedPager` 后，外层只剩空声明和空 cancel |
| `DouDuo/ShortVideoPlayer.swift` | `DYMedia.liveAsset(_:)` | 全仓无调用；直播 HLS 由 VLC 链路处理 |

## 第二批：候选（需等 v11 编译通过 + 真机冒烟后再删）

| 位置 | 候选 | 备注 |
| --- | --- | --- |
| `DouDuo/DYAccountSnapshot.swift` | `DYAccountSnapshotMain` | `#if ACCOUNT_SNAPSHOT_MAIN` 的测试入口，命令行脚本可能用 `-D` 编译；保留 |
| `DouDuo/DYImageXUploader.swift` | `DYImageXLogicMain` | `scripts/test_imagex_upload.py` 的测试入口；保留 |
| `DouDuo/DYLiveIM.swift` | `DYLiveIMMain` | 测试入口；保留 |
| `DouDuo/FollowLiveLogic.swift` | `DYFollowLiveLogicMain` | 测试入口；保留 |
| `DouDuo/DouyinExpandableTitle.swift` | `DYClassicExpandableTitle` | 旧标题控件，当前无调用；`docs/ui-modes.md` / 旧静态测试仍提到，先保留 |
| `DouDuo/FCFeedback.swift` | `FCFeedbackScreen` | v11 设置页移除反馈入口后无引用；文件内可能还有其他反馈网络工具被引用，需拆分后再处理 |
| `DouDuo/ODNotices.swift` | `ODNoticesScreen` | 设置页移除通知入口后无引用；`ODNoticeStore` 等其余类型仍可能被使用 |
| `DouDuo/ODDouyinAccount.swift` | `ODAboutSections` | 旧关于页组件，现在关于页由 `DYSettingsScreen.swift` 的 `DDAboutScreen` 实现 |
| `DouDuo/DouyinFeedView.swift` | `DYCommentEmoji` / `DYCommentImageViewer` | 旧评论表情 / 图片查看器，当前无引用；需确认是否被无障碍或动态路径使用 |
| `DouDuo/DouyinExtras.swift` | `DYCollectedMusicScreen` | 旧收藏音乐页，无引用 |
| `DouDuo/DouyinMessages.swift` | `DYForwardPresentation` / `DYForwardMenu` | 旧转发菜单，当前走 `DYUpstreamNativeForwardPanel`；`scripts/test_live_playback_gate.py` 有静态提及 |
| `DouDuo/DouyinRelatedSearch.swift` | `DYRelatedQuery` | 仅类型声明无引用，`DYRelatedSearchScreen` 本身保留 |
| 多个文件 | 17 个未使用 `private` 成员（如 `DYAppLogin.nativeForm`、`DYNavigationDock.showsInlineCleanControl`、`DouyinFeedView.foldPanes` 等） | 其中 `DouDuoApp.appDelegate` 是 `@UIApplicationDelegateAdaptor` 隐式使用，禁止删除；其余等编译警告 / 真机回归后再分批处理 |

## 第三批：暂不处理

- 测试入口（`*Main`）和 ObjC / 反射 / 无障碍可能用到的类型：即使静态扫描无引用也先保留，避免破坏 `scripts/` 提取编译或运行时行为。
- `DYPagerWindow.swift` 文件中的 `DYPagerPlaceholder` / `DYPagerStack` 仍被 `DYFeedPager.swift`、`DouyinExtras.swift` 使用，不能按文件名整文件删除。
- AppIntents / SwiftUI `@main` / `#if` 条件编译里的代码，静态引用计数可能低估，统一按人工确认后再删。