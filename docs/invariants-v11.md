# 隐式不变量清单（v11）

本文件记录当前最关键的隐式不变量、可形式化验证的部分、已有测试映射，以及已经发现过的反例。**全代码库「所有」隐式不变量无法一次性穷举**；这里按模块列出核心不变量，未覆盖部分标为「待验证」，后续按同样格式补充。

状态说明：✅ = 已有属性测试 / 源码静态测试；🧪 = 有反例或边界案例；⏳ = 需要真机或后续测试。

## A. 文案自动展开（`DYCaptionAutoExpand` / `DYAdaptiveCaption`）

| 不变量 | 证明 / 验证 | 状态 |
| --- | --- | --- |
| A1. `enabled == false` 时自动展开预算必须为 0，任何高度都不自动展开 | `budget` 里 `guard enabled else { return 0 }`；穷举测试 `smartBudgetNeverExceedsEitherSafetyBoundary` | ✅ |
| A2. 智能模式预算 = `min(max(0, like), max(0, safe))`，不会超过任一边界 | 由 `DYCaptionAutoExpand.budget` 直接代数定义；同一测试穷举 like/safe | ✅ |
| A3. 全屏 / 铺满视频下方没有留白时（`videoSafeMaxHeight == 0`），智能模式不自动展开，文案不能盖住视频 | `fittedVideoBottom == nil` 返回 0；`fullScreenVideoNeverAutoExpandsInSmartMode` 穷举高度均为 false | ✅（源码+纯逻辑）；⏳ 真机截图确认 |
| A4. 自动展开当且仅当 `budget > 1 && fullHeight > 0 && fullHeight <= budget + 0.5 && withinLineLimit` | 与 `DYCaptionAutoExpand.autoExpanded` 实现逐项等价；`autoExpandOnlyWhenWholeCaptionFitsBudgetAndLineLimit` 穷举 | ✅ |
| A5. 手动展开（`expanded == true`）时 `showsFull` 恒为 true，不经过内部 ScrollView 或 `maxHeight` 裁切 | `showsFull` 以 `expanded || ...` 开头；`manualExpansionAlwaysShowsWholeCaptionWithoutClipping`；静态检查确认无 `ScrollView` / `maxHeight` | ✅ |
| A6. 两行内短文案 `isShortByLines` 边界为 `lineHeight * 2 + 4` | `shortCaptionShowsFullyWithoutExpandButton` 测 44 / 44.5 边界（lineHeight=20） | ✅ |
| A7. 最长行数上限只影响「自动展开」，不影响手动展开 | A5；`lineLimitIsOnlyAppliedWhenConfigured` | ✅ |

**反例记录**：
- 🧪 旧规则「只按点赞按钮顶部判断」存在反例：`likeTopMaxHeight = 320, videoSafeMaxHeight = 0, fullHeight = 60` → 旧逻辑自动展开，文案盖在全屏视频上。v11 用 `min(like, safe)` 后预算为 0，反例不再触发。
- 🧪 v10 旧实现用外层 `frame(maxHeight:)` 裁切文案，`fullHeight > infoMaxBlockHeight` 时手动展开仍被截断。v11 移除高度上限，手动展开按原生完整高度显示。

## B. 横屏与方向

| 不变量 | 证明 / 验证 | 状态 |
| --- | --- | --- |
| B1. 长按「更多」菜单不再出现方向锁入口，避免 sheet 收起与旋转同事务卡死 | `test_orientation_and_nav_slots.py`、`test_v11_regressions.py` 均断言 `DYOrientationLock.moreIdentifier` 不在 FEED/CHROME 中 | ✅ |
| B2. App 支持方向优先级：直播方向锁 > 视频页横屏锁 > 全局横屏设置 > 系统默认 | `DouDuoApp.swift` 顺序断言（`test_app_delegate_priority`） | ✅ |
| B3. `DYVideoLandscape.active == true` 时，视频页必须隐藏信息 / 按钮列 / 评论输入并显示「退出横屏」；退出后恢复 | 源码接线 + 真机检查；当前仅有静态 ID 断言 | ✅ 静态；⏳ 真机 |
| B4. 全局横屏开启时进入「横屏观看」不重复转屏；退出视频横屏回到全局横屏状态 | `DYVideoLandscape.enter/exit` 中有 `DYOrientationLock.current == .landscape` 分支 | ⏳ 真机验证 |
| B5. 转屏操作不在 SwiftUI 按钮事务内同步执行 | `DYOrientationLock.set` 使用 `asyncAfter`；`DYVideoLandscape.apply` 使用 `DispatchQueue.main.async`；静态断言 | ✅ |

## C. 主页、关注与文案

| 不变量 | 证明 / 验证 | 状态 |
| --- | --- | --- |
| C1. `DYUser.douyinId` 优先非空 `uniqueId`，否则非空 `shortId`，全空返回 nil | `DYUser` 计算属性源码检查；JS 映射 `unique_id` / `short_id` 检查 | ✅ 静态；建议后续抽纯模型单测 |
| C2. 作者主页 `expandBio == true` 时简介无行数限制且作品网格自然下移 | `DYUserHeader(user: u, expandBio: true)` + `lineLimit(expandBio ? nil : 3)` + `fixedSize` 静态检查 | ✅ |
| C3. 已关注作者不再在视频页头像下显示绿色对勾；未关注才显示红色加号 | 代码块 `if !followed { DYAuthorFollowMark(followed: false) }`；静态测试 | ✅ |
| C4. 我的主页不再出现右上角重复账号入口 | 断言 `douyin.mine.accounts.toolbar` 不存在 | ✅ |

## D. 评论输入栏

| 不变量 | 证明 / 验证 | 状态 |
| --- | --- | --- |
| D1. 输入栏布局顺序：输入框在左，相册 → 表情 → 发送在右 | 静态顺序断言 `test_comment_input_bar_order_and_send_button` | ✅ |
| D2. 发送操作只在有内容 / 图片且非发送中执行；键盘回车触发同一发送路径 | 源码检查 `.submitLabel(.send)` / `.onSubmit`；`hasCommentContent` 守卫 | ✅ 静态；⏳ 真机键盘验证 |
| D3. 输入 `@` 时最近好友面板逻辑保留 | 旧交互代码未删除；`mentionPanel` 仍在 | ⏳ 真机 |

## E. 滑动手势与分页

| 不变量 | 证明 / 验证 | 状态 |
| --- | --- | --- |
| E1. 2 倍速区域只占左右各 16%，中间区域不会被误触 | `boostEdgeFraction = 0.16`；静态测试 | ✅ |
| E2. 手势识别器不吞掉 SwiftUI 触摸（`cancelsTouchesInView = false`，pan 不延迟 touches） | 静态测试逐项断言 | ✅ |
| E3. 滚动状态由 `DYFeedPager` 内部维护，外层页面不因 scroll 开始/结束整体重绘 | `userScrolling` / `scrollEndTask` 仅在 `DYFeedPager`；Extras 无残留 | ✅ |

## F. 菜单与设置

| 不变量 | 证明 / 验证 | 状态 |
| --- | --- | --- |
| F1. 分享面板、视频设置面板与设置页统一深色玻璃风格 | `.environment(\.colorScheme, .dark)` + 深色卡片 / 白色半透明控件静态检查 | ✅ |
| F2. 设置页不包含「反馈与通知」分组（问题反馈 / 我的反馈 / 通知） | 静态测试断言三项均不存在 | ✅ |

## 尚未覆盖 / 待补不变量

- `DYFeedPager` 切换页面时 `currentID` 与 LazyVStack 挂载窗口的索引一致性；目前没有纯逻辑模型可直接抽测。
- `DYVideoFit.commentPlacement` 的边界已有 `DYVideoFitTests`，但极端视频比例（宽高比 > 3 或接近 0）尚未穷举。
- 直播 `DYLiveOrientation.lock` 的「离开直播间必须 followSystem」依赖调用方纪律，可增加运行时断言或单测。
- 全代码库静态扫描发现的第二批死代码删除后，需要回归验证上述不变量不受影响。