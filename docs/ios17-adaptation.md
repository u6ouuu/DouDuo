# iOS 17 适配说明

本仓库基于上游 `81199000/DouDuo`（MARKETING_VERSION 3.1.0 / build 159）做了 **源码级 iOS 17 适配**：
`deployment target` 从 iOS 26.0 降到 17.0，iOS 18 / 26 / 27 才有的 API 统一收敛到兼容层 `DouDuo/DDCompat.swift`，
在 iOS 18+ 上保持原行为，在 iOS 17 上走降级实现。

> 说明：本适配在 Linux 环境完成，**无法在本机用 Xcode 编译验证**，属于静态适配；编译时若遇到个别签名/类型问题，
> 按 Xcode 报错微调即可（改动点都集中在 `DDCompat.swift` 与下列文件）。

## 一、工程配置

| 文件 | 改动 |
| --- | --- |
| `project.yml` | `deploymentTarget: iOS "26.0"` → `"17.0"` |
| `DouDuo.xcodeproj/project.pbxproj` | 两处 `IPHONEOS_DEPLOYMENT_TARGET = 26.0` → `17.0`；把新增的 `DDCompat.swift` 注册进 app target 的 Sources |
| `README.md` / `.github/workflows/build-unsigned.yml` | 文案与注释同步为「最低 iOS 17；仍用 Xcode 27 镜像编译」 |

> 注意：代码里仍保留了 `if #available(iOS 27.1, *) { … }` 等分支，分支内引用了 iOS 27 SDK 的符号
> （`reservedRegions`、`DeviceHinge`、`toolbarVerticalBehavior`、`toolbarMinimizationBehavior` 等）。
> 因此 **仍然要求 Xcode 27（iOS 27 SDK）编译**；运行时 iOS 17–27.0 不会进入这些分支。
> 如果想用 Xcode 26 及更低的 Xcode，需要另外把这批 27.1 专属视图整段删掉，本适配未做该裁剪。

## 二、新增兼容层：`DouDuo/DouDuo/DDCompat.swift`

| 符号 | iOS 26+ / iOS 18+ 走系统实现 | iOS 17 降级实现 |
| --- | --- | --- |
| `DDGlass`（`.regular` / `.clear` / `.identity`，`.tint(_:)`、`.interactive(_:)`） | 包装系统 `Glass` | 纯数据占位，配合下面 modifier 使用 |
| `View.ddGlassEffect(_:in:)` | `glassEffect` | `.background { 形状内 .ultraThinMaterial + tint 叠加 }`；`.identity` 不加底 |
| `dyScrollEdgeEffectHidden(_:for:)` | `scrollEdgeEffectHidden` | no-op |
| `dyToolbarVisibility(_:for:)` | `toolbarVisibility`（iOS 18） | 旧 `.toolbar(_:for:)` |
| `dyToolbarBackgroundVisibility(_:for:)` | `toolbarBackgroundVisibility`（iOS 18） | `.toolbarBackground(_:for:)`，单/双 placement 两个重载 |
| `dyToolbarMinimizationNever(for:)` | `toolbarMinimizationBehavior(.never, for:)`（iOS 27） | no-op |
| `dyOnScrollPhaseChange(_:)` | `onScrollPhaseChange`（iOS 18） | no-op（调用处另加手势兜底） |
| `dyUserScrollFallback(_:)` | no-op | `simultaneousGesture(DragGesture(minimumDistance: 5).onChanged { … onInteract() })` |
| `DDMutex<Value>` | — | `NSLock` 实现的 `withLock`，替代 iOS 18 才有的 `Synchronization.Mutex` |
| `DYGlassProminentButtonStyle` | `.buttonStyle(.glassProminent)` | `.buttonStyle(.borderedProminent)` |
| `Color.ddMix(with:by:)` | `Color.mix(with:by:)`（iOS 18） | 通过 `UIColor` 分量线性插值 |

## 三、逐文件改动

- **玻璃效果** `.glassEffect(` → `.ddGlassEffect(`（共 32 处）：
  `DYChatComposer.swift`、`DYChatHeader.swift`、`DYConceptChrome.swift`、`DYMoreBubble.swift`、`DYNavTint.swift`、
  `DYOfflineDownloadScreen.swift`、`DYForwardFeedback.swift`、`DYNavigationDock.swift`、`DouyinDuoLayout.swift`、
  `DouyinExtras.swift`、`DYFeedPager.swift`、`DYSearchPresentation.swift`、`DYStorageScreen.swift`、`DouyinFeedView.swift` 等。
- **滚动边缘效果** `.scrollEdgeEffectHidden(` → `.dyScrollEdgeEffectHidden(`（5 处）：`DYOfflineDownloadScreen.swift`、`DYStorageScreen.swift`、`DouyinFeedView.swift` 等。
- **工具栏可见性** `.toolbarVisibility(` / `.toolbarBackgroundVisibility(` → `.dyToolbarVisibility(` / `.dyToolbarBackgroundVisibility(`（4 + 5 处）：`DYNavigationDock.swift`、`DouyinExtras.swift`、`DouyinFeedView.swift` 等。
- **`DouyinFeedView.swift`**：`.toolbarMinimizationBehavior(.never, for: .navigationBar)` → `.dyToolbarMinimizationNever(for: .navigationBar)`；并把 iOS 18 的新式 `Tab("…", systemImage:value:)` 拆成 `systemTabView` 的 `if #available(iOS 18.0, *)` 分支与老式 `TabView + .tabItem + .tag + .badge` 分支（`mineTab`/`messagesTab`/`homeTab` 内容完全复用）。
- **`DYMessageLayoutProbe.swift`、`DYForwardLayoutProbe.swift`**（仅 DEBUG）：调试用 `TabView` 同样加 iOS 18 新式 / 老式两套分支。
- **`DYStorageScreen.swift`**：`.buttonStyle(.glassProminent)` → `.modifier(DYGlassProminentButtonStyle())`。
- **`DYCacheLimit.swift`、`DouyinVideoCache.swift`**：去掉 `import Synchronization`，`Mutex(...)` → `DDMutex(...)`（两处只用了 `withLock`）。
- **`DYVideoOptionsPanel.swift`**：`.onScrollGeometryChange(for: Bool.self) { … } action: { _, atTop in … }`（双参版本需 iOS 18）→ `.modifier(DYScrollTopObserver(atTop: $listAtTop))`（复用 `DouyinDuoLayout.swift` 里已有的结构体）。
- **`DYFeedPager.swift`**：`.onScrollPhaseChange` → `.dyOnScrollPhaseChange`；在其已有的 `simultaneousGesture(DragGesture(...))` 里加 iOS 17 兜底（拖动时置 `scrollMoving = true`，松手 300ms 后复位）。
- **`DouyinExtras.swift`、`DYSearchPresentation.swift`**：`.onScrollPhaseChange` 改为 `.dyOnScrollPhaseChange` 后追加 `.dyUserScrollFallback { … }`（iOS 17 用拖动识别 `userScrolled`）。
- **`DYSearchPresentation.swift`**：`accent.mix(with: .white, by: 0.4)` → `accent.ddMix(with: .white, by: 0.4)`。

### 核对后确认无需改动（iOS 17 可用）

`onGeometryChange(for:of:action:)` 单参版本（iOS 16+，工程 26 处均为单参）、`@Entry`（Xcode 16+ 编译，运行时 iOS 13+）、
`MainActor.assumeIsolated`、`Task.sleep(for:)`、`ContinuousClock`、`OSAllocatedUnfairLock`、`scrollPosition(id:)`、
`scrollTargetBehavior/Layout`、`containerRelativeFrame`、`sensoryFeedback`、`contentTransition`、`symbolEffect`（iOS 17）、
`Button("…", systemImage:)`（iOS 17）、`.toolbarColorScheme`、`.presentationBackground/…`（iOS 16）等。
`reservedRegions`/`DeviceHinge`/`onHingeChange`/`toolbarVerticalBehavior` 等 iOS 27.1 符号均已在原有 `@available(iOS 27.1, *)` 或 `if #available(iOS 27.x, *)` 保护内。

## 四、如何编译出 IPA

### 方式 A：GitHub Actions（最省事）

1. 把本目录推到你自己 fork 的仓库（或用 GitHub CLI：`gh repo fork 81199000/DouDuo --clone=false` 后推送）。
2. 仓库 **Actions → Build unsigned IPA → Run workflow**。
3. 等约 20–30 分钟（首次要下载 VLCKit），在 workflow 的 **Artifacts** 里下载未签名 IPA。
4. 用 Sideloadly / 爱思助手 / 一键签 等工具用你自己的 Apple ID 签名安装到 iOS 17 设备。

### 方式 B：本机 Mac（Xcode 27）

```bash
# 1) 下载 VLCKit（约 1GB，只需一次）
sh scripts/fetch-vlckit.sh

# 2) 如改过 project.yml 可重新生成工程（可选，仓库里的 .xcodeproj 已改好）
xcodegen generate

# 3) 归档未签名包
xcodebuild -project DouDuo.xcodeproj -scheme DouDuo -configuration Release \
  -destination 'generic/platform=iOS' \
  -archivePath build/DouDuo.xcarchive -derivedDataPath build/DerivedData \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY="" \
  CODE_SIGN_ENTITLEMENTS="" DEVELOPMENT_TEAM="" PROVISIONING_PROFILE_SPECIFIER="" archive

# 4) 打包成 IPA
python3 scripts/package_unsigned.py build/DouDuo.xcarchive/Products/Applications/DouDuo.app build/ipa
```

产物在 `build/ipa/` 下，签名安装方式同上。

## 五、已知限制

- 未做真机/模拟器编译验证；如编译报错，优先看 `DDCompat.swift` 里的签名（如 `ddGlassEffect` 的泛型约束、`dyToolbarBackgroundVisibility` 的 placement 参数类型）。
- `.ddGlassEffect` 在 iOS 17 上用 `ultraThinMaterial` 近似液态玻璃，视觉与 iOS 26 原生 `glassEffect` 有差异（无高光描边/折射），但可读性与层级保留。
- `dyOnScrollPhaseChange` 在 iOS 17 上为空实现，相关逻辑由 `DYFeedPager` 的手势兜底与 `dyUserScrollFallback` 补偿。
- 顶部/底部滚动渐隐（`scrollEdgeEffectHidden`）在 iOS 17 上不生效。
- `.tabBar` 相关的 `toolbarVisibility/.toolbarBackgroundVisibility` 在 iOS 17 上退化为旧版 `.toolbar(_:for:)`/`.toolbarBackground(_:for:)`，仅影响经典底栏隐藏逻辑。

## 六、v2 修复（真机反馈）

1. **评论区昵称 / 时间 / 点赞数 / 「展开回复」文字消失**：`Theme.swift` 的 `themeTextPrimary/themeTextSecondary` 原来返回 `Color.primary` / `Color.secondary`（层级样式）。iOS 17 上把这种样式通过 `.foregroundStyle(...)` 挂在 HStack/VStack 容器上时整块不渲染（只占位不出像素）；改成具体的动态语义色 `Color(uiColor: .label)` / `Color(uiColor: .secondaryLabel)` 后正常。
2. **打开评论后上方视频消失**：`DYBottomSheetPresenter` 用 `fullScreenCover + presentationBackground(.clear)` 做底部面板，iOS 17 只要内容里有 `.sheet/.alert`（评论面板的重新登录、重发、删除确认都有）就会把透明背景变成不透明黑底（iOS 18 起修复）。新增 `DYClearCoverBackgroundIfNeeded`：iOS 18 以下把弹出层承载视图链的背景刷透明，视频恢复可见；iOS 18+ 保持系统行为。

## 七、v3 全量排查与优化（同类问题清尾）

在 v2 修复评论区后，把「iOS 17 上容器级层级样式不渲染 / 透明 `fullScreenCover` 变黑」这两类问题在全库做了清尾：

1. **层级样式 `Color.secondary` / `.secondary` / `.tertiary` 全量替换**（27 个文件）：`DDAppearance.swift` 新增具体动态色 `Color.ddPrimaryLabel`(= `.label`)、`Color.ddSecondaryLabel`(= `.secondaryLabel`)、`Color.ddTertiaryLabel`(= `.tertiaryLabel`)；把 `.foregroundStyle(.secondary/.tertiary)`、`.foregroundColor(.secondary)`、`Color.secondary` 以及三元表达式里的 `.secondary` 统一替换为上述具体色（含 `DYChatComposer` 聚焦时的「收起」按钮、`DYChatOptionsPopover` 勾选/箭头、`DYConversationCell`、`DYSearchPresentation` 热搜名次默认色等），避免 iOS 17 上同类「文字/图标整块消失」。
2. **转发遮罩层透明背景**：`DouyinMessages.swift` 的 `DYForwardPresentation`（`fullScreenCover + presentationBackground(.clear)` 的透明遮罩，内含 `Color.black.opacity(...)` scrim 与气泡）在 iOS 17 同样会变不透明黑底；`DYClearCoverBackgroundIfNeeded` 从 `private` 改为模块内可见，并挂到 `DYForwardScreen` 上，iOS 17 恢复真正透明遮罩，iOS 18+ 保持系统行为。
3. **确认非 bug / 暂不处理**：
   - iOS 17 评论面板不支持下拉关闭：`DYScrollTopObserver` 在 iOS 17 无法读取滚动位置时有意禁用下拉手势，避免误触。
   - `usesClassicComments` / `DYClassicFeedScreen` / `DYVideoOptionsPanel` 等 `#available(iOS 27.1)` 新布局分支在 iOS 17 走成熟的 legacy/upstream 实现，不影响功能。
   - `DYChatOptionsPopover` 等的其余 `.foregroundStyle(.primary)` 在真机已验证可见，保留。

## 八、v4 界面优化（真机反馈：右侧胶囊太挡视频 / 顶栏对齐）

针对「右边胶囊挡住视频、搜索挪顶栏、顶栏视觉对齐」的需求，改了首页（默认 / 简洁 / 极简三种模式的视频页，即 iOS 17 走的 `DYUpstreamVideoPage` 与 `DYUpstreamFeedScreen`）：

1. **右侧长胶囊 → 官方抖音式独立小圆钮列（`DYCircleRailColumn`，`DYRailCapsule.swift`）**：赞 / 评 / 藏 / 转 四颗各自 44pt 圆形玻璃小钮竖排，数字 11pt 贴在各自圆钮正下方（不再撑在胶囊里），组间距 8pt；「更多」保持独立 44pt 圆钮在最下方（组间距 12pt）。背景从一整条 ~290pt 高的深色长条变成一颗颗小圆，视频右边不再被大面积遮住。长按加速、转发气泡锚点、无障碍标识等行为不变。
2. **数字/尺寸统一常量 `DYDetachedRail`**：`rootActionRail`（简洁 / 极简模式的按钮列 + 顶部模块入口）占位高度改用同一套常量计算（44 + 8 + 列高），模块入口与第一颗赞圆钮间距 8pt，整列底部锚点不变；横屏矮屏圆钮缩到 38pt、间距 4pt。直播频道按钮列（`liveChannelColumn`）同步换成小圆钮。
3. **搜索从胶囊移到顶栏**：`railSlots` 去掉放大镜一格；顶栏新增「搜索」按钮（`douyin.search.top`）；简洁 / 极简模式没有顶栏，搜索仍可从模块菜单进入，并在「更多」里新增第一项「搜索」。
4. **右栏下移**：`actionsLift` 从 56pt 改为 0（横屏矮屏仍留 8pt）。之前视频页整列被额外抬高 56pt 顶到画面中部；现在列底部与左下作者 / 文案底边对齐，再叠加少一格、小圆钮更矮，整列顶部比 v3 下移约 150pt。
5. **顶栏视觉对齐**：原来「关注 / 推荐 / 直播 / 信息 / 头像」各自按内边距宽度排布；现在改成统一等宽格子的居中一行（52 / 48 / 44 / 40pt 四档 `ViewThatFits` 自适应）：`关注 推荐 直播 信息 🔍 头像`，每格 44pt 高触摸区，文字、20pt 线框放大镜、26pt 头像中心落在同一网格与同一水平轴；「信息」未读红点改为贴在文字右上角（不再依赖左右内边距的魔法偏移）。

## 九、v5 功能优化

1. **进度条显示时长**（`ShortVideoPlayer.swift` → `PlayerPage.progressBar`）：进度条上方加一行 11pt 半透明白色小字，左端当前时间、右端总时长（如 `0:12 … 1:23`），和进度条同宽两端对齐、带阴影；拖动进度条时跟着拖到的位置走（拖动放大气泡继续保留）。简洁 / 极简模式进度画在模块圆环上、本就没有底部进度条，不受影响。
2. **「更多」菜单加「复制文案」**（`DouyinFeedView.swift` → `DYUpstreamVideoPage.moreItems`）：新增 `douyin.copy.caption` 一格，复制 `item.desc`（去首尾空白）到剪贴板并弹「已复制文案」；文案为空时提示「这条没有文案」。
3. **作者资料页右上角「···」菜单**（`DouyinExtras.swift` → `DYAuthorScreen`）：原 `blockMenu`（只有拉黑、且未识别自己 / 未登录时整个不显示）改为 `moreMenu`，始终显示：
   - **复制简介**：复制资料页简介（签名）全文，下方橙字提示「简介已复制」；简介为空时不可点。
   - **保存头像**：下载头像原图（`DYSaver.saveImage(url:)`，走与视频保存相同的相册权限与媒体请求头）存入相册，提示「头像已保存到相册」。
   - **拉黑 / 解除拉黑**：仅别人的主页显示（`canBlock`），逻辑不变，与上面两项之间加分割线。

## 十、v6 交互与评论面板重做

1. **聊天页头像胶囊移到右上角**（`DYChatHeader.swift`、`DouyinMessages.swift`）：
   - 原 `chatPane` 左上角浮层（`.padding(.top, messageTopInset)`）里的「头像 + 昵称 + 箭头」胶囊会压住第一条消息；删掉该浮层，改为导航栏 `ToolbarItemGroup(placement: .primaryAction)`，紧挨在右上角「···」左边显示（`chatToolbarHeader` + `chatOptionsButton`）。
   - 胶囊改紧凑尺寸（头像 30pt、文字 `subheadline semibold`、昵称最多 112pt 省略号、总高约 40pt）以适配 44pt 导航栏；名字为空时兜底显示「聊天」，`accessibilityIdentifier("douyin.messages.chat.header")` 保持不变；外层 `.tint(.primary)` 避免被导航栏染蓝。
   - 原生聊天记录顶部留白从 `messageTopInset + 72` 收回到 `messageTopInset + 10`（胶囊不再浮在消息上）。
2. **评论面板圆角收小**（`Theme.swift`）：`DDTheme.sheetCornerRadius` 32 → 20，评论 / 分享 / 更多面板顶部统一用这个值。
3. **评论面板重做**（`DouyinFeedView.swift` → `DYCommentPanel`，iOS 17 走 `upstreamBody`）：
   - **面板头** `upstreamHeader`：顶部加 36×4pt 小拖条（可按住下拉关闭，复用 `DYPanelDismissGesture`），标题 16pt semibold，关闭键改为 34pt 圆形灰底按钮（42pt 点击区）；分割线换成 0.5pt、10% 透明度的细线，不再用系统 `Divider` 在玻璃上发白。
   - **底部输入栏重排**：去掉 `@` 按钮（点了艾特的是评论里的人，不是好友）；左侧「表情」「图片」统一 34×40pt 点击区 + 19pt 图标；输入框胶囊加高到 40pt、左右 14pt 内边距、10% 底色 + 1pt 描边（聚焦时描边变主题色），「收起键盘」按钮移到胶囊内部右侧（不再单独占一列）；发送键做成 38pt 圆形：有内容时主题色实底 + 白纸飞机，无内容时淡灰实底，发送中转圈。
   - **修 bug：输入栏贴底压 Home 条**。iOS 17 分支原来 `.padding(.bottom, 8)` 无视底部安全区，现统一 `max(10, bottomSafeArea + 6)`（约 40pt），不再和 Home 指示条重叠。
   - 回复提示行改成胶囊小条（带回车箭头图标 + 取消按钮）。
4. **输入法打「@」弹出最近联系的好友**（`mentionQuery` / `mentionPanel` / `loadRecentFriends`）：
   - 监听输入框文本：最后一个 `@` 之后还没空格 / 换行且不超过 16 个字符时，输入栏上方出现「最近联系」卡片（横滑 46pt 圆头像 + 昵称，最多 24 人）；可继续打字按昵称过滤；点人后把 `@xx` 替换为 `@昵称 ` 并自动收起、保持键盘聚焦；删掉 `@` 或选中后 `mentionQuery` 变 nil 自动消失。表情面板打开时自动收起表情。
   - 数据源：先 `DYMessageCache.shared.prepare()`，有登录会话时用 `DYNativeConversationSync.read(...)` 取私信会话里最近聊过的单聊好友（`kind == 1 && !stranger`，已按最近消息时间倒序，按会话 id 去重）；拿不到或未登录再退回 `bridge.followingUsers()`（「我关注的人」）；仍为空则显示提示文字。原「评论区作者」回退候选删除。
   - `accessibilityIdentifier`：卡片容器 `douyin.comment.at`（原 @ 按钮的 id 改名给卡片），每个候选 `douyin.comment.mention`。
5. **视频页：评论键从圆钮列去掉 + 双击画面打开评论**（`DouyinFeedView.swift` → `DYUpstreamVideoPage`、`DYDetachedRail.columnHeight`）：
   - `railSlots` 删除 `douyin.comments` 一格，圆钮列只剩 赞 / 藏 / 转 三颗 + 下方「更多」；`rootActionRail` 占位高度 `columnHeight(slots:)` 4 → 3（直播频道列原本就是 3 颗，两个频道占位一致，切模块不位移）。
   - 双击手势回调改走 `handleDoubleTap()`：按设置执行，默认调用 `onComments()` 打开评论区（不再点赞、不闪红心）。
6. **新设置项「双击屏幕」**（`DYSettingsScreen.swift` → 设置 → 播放）：`DYDoubleTapAction`（`UserDefaults` key `dy_double_tap_action_v1`），三选一：`打开评论`（默认）/ `点赞`（恢复官方双击点赞 + 红心动画）/ `不响应`；行副标题实时显示当前行为说明，`accessibilityIdentifier("settings.doubleTap")`。
7. **其他小优化**：评论区标题 / 报错 / 提示文字在深色玻璃上的对比度按 `ddSecondaryLabel/ddTertiaryLabel` 统一；发送按钮、图标键都有明确无障碍标签；`DYUpstreamVideoPage` 内两处双击回调（播放器与图集）统一走 `handleDoubleTap()`。

## 十一、v7 细节修正、顶栏重排、弹幕位置与版本区分

1. **进度条时长贴合进度条**（`ShortVideoPlayer.swift` → `progressBar`）：`当前时间 / 总时长` 小字不再单独占一行（原来被 `padding(.top, 20)` 顶到进度条上方 22pt 悬空），改为 overlay 在进度条上方那 20pt 透明拖动热区里，底对齐、离进度条 3pt，左右宽度与进度条严格一致；拖动时文字跟随 seek 位置。
2. **「双击打开评论」改为可选开关，默认关闭**（`DYSettingsScreen.swift`、`DouyinFeedView.swift`）：
   - 删除 v6 的三选一 `DYDoubleTapAction`，改为 `DYDoubleTapOption`（`UserDefaults` key `dy_double_tap_comments_v1`，默认 `false`），设置 → 播放 →「双击打开评论」是开关，`accessibilityIdentifier("settings.doubleTap")`。
   - **关闭（默认）= 官方原样**：双击画面点赞（红心动画）+ 圆钮列保留评论键（4 颗：赞/评/藏/转）。
   - **开启**：双击画面打开评论区、双击点赞失效；`railSlots` 隐藏评论键（3 颗：赞/藏/转）；`rootActionRail` 的 `columnHeight(slots:)` 跟着 `doubleTapComments ? 3 : 4`。
3. **顶栏按官方布局重排**（`DYUpstreamFeedScreen.topBar` / `topBarRow(spacing:side:)`）：由 6 格等宽居中改为「左页签 / 右图标」两组——左侧紧凑排列「关注 / 推荐 / 直播 / 信息（红点在字右上）」、右侧靠边放放大镜搜索（21pt semibold）+ 我的头像（28pt 圆），中间 `Spacer` 留白；`ViewThatFits` 三档收紧（spacing 20/16/12，边距 18/14/10）；所有 id 不变（`douyin.channel.*` / `douyin.messages.top` / `douyin.search.top` / `douyin.mine.top`）。
4. **弹幕显示位置可调**（`DouyinExtras.swift` → `DYDanmakuPolicy.Area`，设置 → 弹幕 →「弹幕位置」）：
   - `top` 顶部（默认，沿用原上方 1/3）、`middle` 中部（36%–66%）、`bottom` 底部（60%–高度-200，避开作者文案和右侧圆钮）、`full` 全屏（标题栏下沿到 88% 高度）。
   - `region(height:topInset:density:area:)` 新增 `area` 参数（默认 `.top` 兼容旧调用），`DYDanmakuLayer` 读 `dy_danmaku_area_v1` 传入；不改引擎，只改 clip 区域 `regionTop/regionHeight`。
5. **「关于」页区分原版与适配版**（`DYSettingsScreen.swift` → `DDAboutScreen`、新增 `DDAdaptation`）：
   - 顶部版本号下加胶囊徽标「iOS 17 适配版 · v7」（`douyin.about.adaptation`）。
   - 新增「版本信息」分组：原版（抖多 3.1.0 (159) · `81199000/DouDuo`）与 本适配版（适配 v7 · iOS 17.0 起 · `u6ouuu/DouDuo`），footer 说明是非官方适配版、版本号沿用未改。
   - 版本分组：原版更新内容、**适配更新记录**（本地 v1–v7 清单 sheet，离线可看）、原版开源仓库、**适配版开源仓库**。
   - 设置列表里的「关于抖多」右侧改为 `v3.1.0 · 适配 v7`。
6. **包名改动，版本号不动**：Bundle ID `me.rrmm.douduo` → `com.u6ouuu.douduo17`（`project.yml`、`DouDuo.xcodeproj/project.pbxproj`、`DYAccounts.swift` 钥匙串 service 同步改为 `com.u6ouuu.douduo17.accounts`）；`CFBundleShortVersionString` 仍为 3.1.0、`CFBundleVersion` 仍为 159（`project.yml` 未动），产物文件名以 `-v7` 区分。

## 十二、v8 抖音新版菜单、长按呼出、文案不遮视频、弹幕自定义与完整显示

1. **更多菜单改为抖音新版底部菜单**（`DYMoreBubble.swift` → `DYUpstreamMoreSheet`，`DouyinFeedView.swift` → `DYUpstreamVideoPage`）：
   - 长按屏幕中间呼出（`PlayerGestureView` 原有中间 30%–70% 长按识别，`DYUpstreamVideoPage` 向 `PlayerPage.external` 传 `onContextMenu`）；两侧长按仍是 2 倍速，按住下滑锁定保留。
   - 去掉右侧圆钮列里的「···」更多按钮（`actions` 删除 `moreMenu(fg)`）。
   - 样式对齐抖音新版：底部毛玻璃抽屉 + 拖条、右上圆形关闭；顶部 4 列分隔长卡片（复制文案 / 下载 / 铺满 · 红高亮 / 听书，内容多时含搜索）；中间 3 列圆角方块卡片（静音 / 发弹幕 / 稍后再看 / 沉浸 / 锁横屏 / 连播）；底部列表卡片：倍速直接做成 `0.5–3.0` 胶囊行（当前档红色，点选即生效）、不感兴趣、设置 >。
   - 保留全部 `accessibilityIdentifier`（`douyin.quick.speed`、`douyin.quick.fit`、`douyin.morePanel` 等）；`DYMoreBubble` 旧对话框的图标底板也统一为圆角矩形。
2. **文案自动展开、展开后不遮视频**（`DouyinExpandableTitle.swift` → `DYAdaptiveCaption`，`DouyinFeedView.swift` → `DYUpstreamVideoPage.info` / `fittedVideoBottom` / `infoMaxBlockHeight`）：
   - 页面记录自身尺寸，按 `DYVideoFit.contentSize` + `fitVerticalBias` 算出竖屏 fit 后的视频画面底边；信息块（头像 / 昵称 / 日期 / 文案）整体限制在「视频底边 + 8pt」以下，超出部分在文案区域内部滚动，头像不可能再压到视频。
   - 自动展开判定：全文高度能完整放进视频下方剩余空间且字数 ≤ 72 字（或本身不超过两行）时直接全文显示、不出现「展开」；其余默认折叠两行，点「展开」后在视频下方的剩余高度内滚动，末尾可「收起」。
3. **弹幕位置新增「自定义」可拖动**（`DouyinExtras.swift` → `DYDanmakuPolicy.Area.custom`、`region(...customTop:customHeight:)`；`DYSettingsScreen.swift` → `DYDanmakuBandEditor`）：
   - 新增存储 key `dy_danmaku_custom_top_v1`（默认 0.14）、`dy_danmaku_custom_height_v1`（默认 0.24）；弹幕引擎按整屏高度比例裁剪显示带。
   - 设置 → 弹幕 → 弹幕位置选「自定义」后出现手机屏幕示意预览，手指直接上下拖动半透明弹幕带，松手保存，所有视频通用。
4. **修复横屏 / 竖屏全屏视频显示不完整**（`DYVideoFit.swift`）：
   - 原来只要横竖同向就一律 Aspect Fill，2.17:1 横屏看 16:9、竖屏看 9:16 时会裁掉约 18%。
   - 新增 `cropFraction` 与 `maxCropFraction = 0.06`：同向但裁切超过 6% 时改用 Aspect Fit 完整显示（空余处沿用已有模糊背景），≤ 6% 才铺满；「更多 → 铺满」手动开关仍可强制铺满/完整。
5. **细节对齐**：进度条时间 overlay 内补 `padding(.horizontal, 16*ui)`，当前时间/总时长与进度条两端对齐；顶栏左右边距收紧为 14/12/10，与下方作者信息（12pt）在同一参考线。
6. **关于页**：`DDAdaptation.release` 改为 `v8`，更新记录追加 v8；产物文件名以 `-v8` 区分。


## 十三、v9 自定义顶栏布局、返回键归位与视觉统一

1. **自定义顶栏布局**（设置 → 界面 →「顶栏布局」，`DYTopBarLayout`、`DYTopBarLayoutScreen`）：左侧「关注 / 推荐 / 直播 / 信息」与右侧「搜索 / 我的」支持开关显示与拖动排序，存储 key `dy_topbar_layout_v1`，一键恢复默认；左侧全部隐藏时自动保留「推荐」。
2. **返回键统一移到左上角**：视频页（含主页 / 搜索等点进去的播放页）的返回键不再放在右侧点赞上面，统一为左上角圆形玻璃按钮，避开顶部安全区。
3. **圆角与图标风格统一**：所有弹窗 / 菜单 / 抽屉统一大圆角 20pt，菜单内卡片统一 16pt；「更多」与新版底部菜单的图标统一细线框风格与字重，沉浸、静音等图标替换为同一套线框图标，视觉更协调。

## 十四、v10 深色图标、对齐统一与直播横屏修复

1. **iOS 18 深色图标**（`DouDuo/Assets.xcassets/AppIcon.appiconset/icon-dark-1024.png`、`Contents.json`）：保持原图案不变，仅将背景替换为顶部 `#313131` → 底部 `#141414` 的竖向线性渐变；1024×1024 不透明 RGB，边缘按原始抗锯齿重建，无白边 / 杂色；asset catalog 增加 `luminosity: dark` 外观，同时输出 `docs/brand/app-icon-dark.png` 与根目录 `DouDuo-icon-dark-1024.png` 供 Homescreen18 等越狱主题使用。
2. **更多菜单版面收紧**（`DYMoreBubble.swift` → `DYUpstreamMoreSheet`、`DouyinFeedView.swift` sheet detent 620 → 478）：去掉顶部标题栏后只保留系统拖条，卡片区水平边距统一 16pt，底部不再留大片空白；倍速档位字号 12pt、固定单行 `fixedSize` + `layoutPriority`，0.5–3.0 全部单行显示，不再出现「0.\n5」竖排。
3. **左右参考线统一 16pt**：顶栏左右边距 16（窄屏 14/12），右侧搜索与头像按钮视觉外沿对齐；视频信息块（头像 / 日期 / 文案）左侧补 4pt 与进度条 / 时间对齐；左上角倍速角标 / 倍速胶囊 leading 14 → 16，倍速角标不再复用离线提示的预留宽度、胶囊按实际文字收紧；搜索页顶部搜索栏、分类页签、历史 / 联想列表统一 16pt（原搜索栏 20、页签 20）；返回箭头改主题前景色不再发蓝。
4. **作者主页与返回**（`DouyinExtras.swift` → `DYAuthorScreen`）：sheet 场景传入 `onClose` 关闭回调并隐藏顶部返回键，支持下滑 / 点空白直接关闭；`DYEdgeBack.swift` 左缘透明返回感应带从顶部下移 130pt，不再压住导航栏 / 视频左上返回键；视频独立播放器返回键可正常点击。
5. **直播横屏交互与转屏保持**（`DouyinLiveRoom.swift` → `DYLiveRoomPage` / `DYLiveFeed`、`DYLiveLandscape.swift`）：
   - 横屏画面单击空白处：控件显示时立即隐藏，隐藏时立即显示，单击延迟 0.32 秒执行以避开双击点赞；5 秒无操作自动隐藏保留。
   - 旋转 / 退出横屏时记录时间窗，忽略转屏瞬间的残余拖动和 `onDisappear` 拆页，不再把「退出横屏」误判成右滑退出直播或停播，转回竖屏仍留在当前直播间。
6. **关于页与文档**：`DDAdaptation.release` 改为 `v10`，更新记录追加 v10；README 顶部适配更新记录同步；产物文件名以 `-v10` 区分。

## 十五、v11 文案自动展开设置、评论输入栏、横屏观看与视觉统一

1. **视频文案自动展开重做**（`DouyinExpandableTitle.swift` → `DYCaptionAutoExpand` / `DYAdaptiveCaption`，`DouyinFeedView.swift` → `DYUpstreamVideoPage.info`）：
   - 不再按字数拍脑袋，也不再把展开文案塞进内部 ScrollView 裁切；自动展开只在整段文案完整放得下时生效，手动展开始终按原生完整高度显示。
   - 设置 → 视频文案：开关 + 判断方式（智能避让 / 按点赞位置 / 仅视频下方留白）+ 最长行数上限（3 / 4 / 5 行 / 不限）。默认「智能避让」同时受右侧点赞按钮顶部与视频画面下方真实留白限制，全屏 / 铺满视频不会被自动展开文案遮住。
   - 信息区实时测量头像 / 昵称 / 日期头部高度；右侧点赞位置按圆钮列真实高度计算（3 颗 / 4 颗自适应）。
2. **评论输入栏抖音化**（`DouyinFeedView.swift` → `DYCommentPanel`）：输入框占左，相册 / 表情 / 发送按钮靠右，聚焦或输入内容后显示胶囊「发送」；只保留相册与表情功能键，输入 `@` 触发最近好友面板的逻辑不变；键盘回车可直接发送。
3. **横屏体验拆分与修复**（`DYLiveLandscape.swift` → `DYVideoLandscape`、`DYOrientationLock`；`DouyinFeedView.swift`）：
   - 视频页右上新增独立「横屏观看」按钮，直接把当前视频切全屏横屏并隐藏信息 / 按钮列 / 顶栏 / 底栏，左上角显示「退出横屏」；离开页面、切换页签或滑到别条时自动恢复。
   - 原整机锁横屏从长按菜单移入「设置 → 界面 → 全局横屏」，提示语改为「已开启 / 已关闭全局横屏」，与视频页的「横屏观看」区分；转屏改为延迟到下一轮动画后执行，避免在菜单 / 开关事务中同步转屏卡死。
4. **手势与滑动优化**（`PlayerGestureView.swift`、`DYFeedPager.swift`）：两侧长按 2 倍速命中区由左右各 30% 收窄到各 16%（中间 68% 呼出菜单）；识别器不再延迟 / 取消触摸；分页器的 `userScrolling` / `scrollEndTask` 收进分页器内部，滑动开始 / 结束不再触发整页重绘。
5. **资料与关注角标**（`DouyinExtras.swift` → `DYUser` / `DYUserHeader` / `DYAuthorScreen` / `DYMineScreen`）：API 映射新增 `unique_id` / `short_id`，我的与作者主页显示「抖音号：」；作者主页简介直接完整展开，作品网格顺着下移；我的主页顶栏右侧重复的「账号」入口移除，保留头像旁切换账号；推荐页已关注作者头像不再显示绿色对勾，只保留未关注红色加号。
6. **设置与菜单视觉统一**（`DYSettingsScreen.swift`、`DouyinForwardPanel.swift`、`DYVideoOptionsPanel.swift`）：设置页新增顶部应用卡片与深色渐变背景、分组间距，分组更清爽；分享面板与视频设置面板统一为同款深色半透明卡片、白色透明度卡片底与红色 / 主题色选中态。
7. **元数据**：`DDAdaptation.release` 改为 `v11`，关于页 / README / 本文档更新记录同步；未改动版本号 3.1.0 (159)。
