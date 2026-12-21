import SwiftUI

/// 双击视频画面打开评论区（默认关）。
/// 开启后：双击画面 → 打开评论；双击点赞失效；右侧圆钮列里的评论键隐藏。
/// 关闭（默认）＝ 官方原样：双击点赞 + 保留评论键。存在 UserDefaults，播放页实时生效。
enum DYDoubleTapOption {
    static let key = "dy_double_tap_comments_v1"
    static let `default` = false
}

/// 本仓库（iOS 17 适配版）的版本标识：版本号沿用上游 3.1.0 (159) 不动，「关于」里用单独的适配版本区分。
enum DDAdaptation {
    static let release = "v12"
    static let repo = "u6ouuu/DouDuo"
    static let upstreamRepo = "81199000/DouDuo"
    static var repoURL: URL { URL(string: "https://github.com/\(repo)")! }
    static let notes = """
    iOS 17 适配版更新记录（原版 3.1.0 (159) 仅支持 iOS 26 / 27，以下为向下适配与本仓库的改动）

    v1  首次适配 iOS 17：补兼容层（玻璃效果、工具栏、滚动相位、锁等），CI 出未签名 IPA
    v2  修评论区昵称 / 时间 / 点赞 / 展开回复消失，修视频黑屏
    v3  全局替换在 iOS 17 不渲染的层级文字色，转发页同步修黑底
    v4  右侧按钮改圆钮列；顶栏加搜索、头像；简洁 / 极简模式胶囊收紧
    v5  进度条显示时长；更多菜单加「复制文案」；作者页加「复制简介」「保存头像」
    v6  聊天页头像胶囊移到右上角；评论区圆角收小、输入栏重排、打 @ 出最近联系好友；修输入栏压 Home 条
    v7  进度条时长贴合进度条；「双击打开评论」改为可选开关（开启才关双击点赞、隐藏评论键）；顶栏按官方布局左页签 / 右图标；弹幕显示位置可选；关于页区分原版与适配版；包名改为 com.u6ouuu.douduo17
    v8  更多菜单改为抖音新版底部毛玻璃分组卡片，常用项前排；去掉「···」圆钮改长按屏幕中间呼出（两侧长按仍 2 倍速）；短文案自动展开、展开后信息块整体落在视频下方不遮挡；弹幕位置新增「自定义」可拖动；修复横屏 / 竖屏全屏视频显示不完整（裁切超过 6% 自动改为完整显示）；进度条时间两端对齐、顶栏与内容左右对齐
    v9  设置新增「顶栏布局」，可自定义顶栏按钮的显示与顺序；所有返回键统一移到左上角圆形按钮；全应用菜单、弹窗、卡片圆角与图标线条风格统一；更多菜单图标重新绘制更协调
    v10 新增 iOS 18 深色图标（顶部 #313131 → 底部 #141414 线性渐变，图案不变，可用于 Homescreen18）；更多菜单版面收紧、倍速档位单行不折行、左上角倍速角标按文字收紧；顶栏 / 文案 / 进度条时间 / 搜索页左右边距统一对齐；作者主页支持下拉或点空白直接关闭，打开作品返回更顺；直播横屏点画面空白即可切换显示 / 隐藏控件，横转竖保持直播间不退出
    v11 视频文案自动展开重做并做成「设置 → 视频文案」开关 + 判断方式（智能避让 / 按点赞位置 / 仅视频下方留白）+ 最长行数上限，全屏视频不挡画面、手动展开保持原生完整高度不裁切；评论输入栏改为相册 / 表情 / 发送靠右的抖音同款布局，保留输入 @ 的好友面板；视频页新增独立「横屏观看」按钮，全屏横屏左上角可「退出横屏」，原整机锁定横屏移入设置并命名「全局横屏」；长按两侧 2 倍速区域收窄，优化上下滑动响应；作者主页简介直接完整展开，我的 / 作者主页显示抖音号；设置页视觉重构，更多 / 分享 / 视频设置菜单统一深色玻璃卡片风格
    v12 全屏沉浸模式重做：底部玻璃控制台、等宽时间与三套进度条样式（胶囊 / 细线 / 分段）、单击画面显示 / 隐藏控制层、自动隐藏与评论 / 倍速 / 弹幕 / 静音快捷控制，全部可在设置 → 全屏与沉浸里调整；修复评论输入栏发送按钮在键盘弹出时被纵向拉伸；全局「信息」文案统一改为「消息」；个人主页头部与作品网格视觉对齐；设置页新增三套样式（玻璃卡片 / 极简清单 / 仪表盘）并重排分组；主页与更多菜单按钮统一为同心圆角 + 多层柔和阴影
    """
}

/// 完整设置页：「更多 → 设置」点进来。行样式与 GuoDuo 一致：苹果设置同款分组定色图标块、绿色开关 + 标题 / 小字说明 + 右侧控件。
/// 当前视频相关的操作（转发 / 不感兴趣 / 下载 / 倍速 / 静音 / 听书 / 自动连播 / 发弹幕）和铺满宽度都在播放页菜单，这里不重复。
struct DYSettingsScreen: View {
    /// 清缓存后让宿主把当前视频重新挂回播放器
    var onCacheCleared: () -> Void = {}
    var offlineCandidateSource: ((Int) async throws -> [DYAweme])?
    var offlineInteractionBridge: DouyinBridge?

    @Environment(\.dismiss) private var dismiss
    @Environment(\.appTheme) private var theme
    @Environment(\.colorScheme) private var scheme
    @AppStorage(DDAppearance.key) private var appearance = DDAppearance.dark.rawValue
    @AppStorage(DDChromeMode.key) private var chromeMode = DDChromeMode.classic.rawValue
    @AppStorage(DYConceptMetrics.railGlassKey) private var conceptRailGlass = true
    @AppStorage(DYConceptMetrics.capsuleLeftKey) private var capsuleLeft = false
    @AppStorage(DYCameraCutout.key) private var islandRing = true
    @AppStorage(DYDuoStatusPrefs.outerShowKey) private var outerStatusShown = false
    @AppStorage(DDFrameRateCap.key) private var cap60 = false
    @AppStorage(DYDuoStatusPrefs.alignOuterKey) private var alignOuter = false
    @AppStorage(DYDuoStatusPrefs.alignInnerKey) private var alignInner = true
    @AppStorage(DYLetterboxFill.key) private var letterboxBlur = DYLetterboxFill.defaultOn
    @AppStorage(DYAutoPiP.storageKey) private var autoPiP = false
    @AppStorage(DYDanmakuEntry.key) private var danmakuEntryOn = DYDanmakuEntry.defaultOn
    @AppStorage(DYNavTint.key) private var navTint = DYNavTint.black.rawValue
    @AppStorage(DYLaunchMute.key) private var launchMuted = false
    @AppStorage(DYDoubleTapOption.key) private var doubleTapComments = DYDoubleTapOption.default
    @AppStorage(DYDanmakuPolicy.areaKey) private var danmakuArea = DYDanmakuPolicy.Area.top.rawValue
    @AppStorage(DYDanmakuPolicy.customTopKey) private var danmakuCustomTop = DYDanmakuPolicy.defaultCustomTop
    @AppStorage(DYDanmakuPolicy.customHeightKey) private var danmakuCustomHeight = DYDanmakuPolicy.defaultCustomHeight
    @AppStorage(DYHashtagFilter.storageKey) private var blockedHashtags = ""
    @AppStorage(DYFeedExtras.liveKey) private var feedLive = true
    @AppStorage(DYFeedExtras.adKey) private var feedAds = true
    @AppStorage(DYFeedExtras.productKey) private var feedProduct = true
    @AppStorage("douyin_danmaku_v1") private var danmakuEnabled = true
    @State private var danmakuExpanded = false
    @State private var twoFingerExpanded = false
    @AppStorage(DYDanmakuPolicy.densityKey) private var density = DYDanmakuPolicy.Density.standard.rawValue
    @AppStorage(DYDanmakuStyle.fontSizeKey) private var danmakuFontSize = DYDanmakuStyle.defaultFontSize
    @AppStorage(DYDanmakuStyle.opacityKey) private var danmakuOpacity = DYDanmakuStyle.defaultOpacity
    @AppStorage(DYDMNotificationSettings.notifyKey) private var dmNotifications = true
    @AppStorage("douyin_wide_landscape_v1") private var landscapeOnly = false
    @AppStorage("douyin_portrait_mix_v1") private var portraitMix = false
    @AppStorage(DYVideoQuality.wifiKey) private var wifiQuality = DYVideoQuality.auto.rawValue
    @AppStorage(DYVideoQuality.cellularKey) private var cellularQuality = DYVideoQuality.auto.rawValue
    @State private var cacheBytes: Int64?
    @AppStorage(DYOrientationLock.key) private var orientationLock = DYOrientationLock.auto.rawValue
    @AppStorage(DYCaptionAutoExpand.enabledKey) private var captionAutoExpand = true
    @AppStorage(DYCaptionAutoExpand.modeKey) private var captionAutoExpandMode = DYCaptionAutoExpand.Mode.smart.rawValue
    @AppStorage(DYCaptionAutoExpand.maxLinesKey) private var captionAutoExpandMaxLines = 0
    @AppStorage(DYFullscreenChrome.tapHideKey) private var fullscreenTapHide = DYFullscreenChrome.defaultTapHide
    @AppStorage(DYFullscreenChrome.autoHideKey) private var fullscreenAutoHide = DYFullscreenChrome.defaultAutoHide
    @AppStorage(DYFullscreenChrome.progressStyleKey) private var fullscreenProgressStyleRaw = DYFullscreenProgressStyle.capsule.rawValue
    @AppStorage(DYSettingsV12Style.key) private var settingsStyleRaw = DYSettingsV12Style.glass.rawValue

    private var accent: Color { theme.accent.color(for: scheme) }
    private var settingsStyle: DYSettingsV12Style { DYSettingsV12Style(rawValue: settingsStyleRaw) ?? .glass }
    private var fullscreenProgressStyle: DYFullscreenProgressStyle {
        DYFullscreenProgressStyle(rawValue: fullscreenProgressStyleRaw) ?? .capsule
    }

    var body: some View {
        NavigationStack {
            Group {
                switch settingsStyle {
                case .glass:
                    settingsList
                        .listStyle(.insetGrouped)
                        .listSectionSpacing(DYV12Metrics.outerSpacing)
                        .environment(\.defaultMinListRowHeight, DYV12Metrics.listRowHeight)
                case .minimal:
                    settingsList
                        .listStyle(.plain)
                        .listSectionSpacing(DYV12Metrics.elementSpacing)
                        .environment(\.defaultMinListRowHeight, DYV12Metrics.listRowCompactHeight)
                case .dashboard:
                    settingsList
                        .listStyle(.insetGrouped)
                        .listSectionSpacing(DYV12Metrics.elementSpacing)
                        .environment(\.defaultMinListRowHeight, DYV12Metrics.listRowCompactHeight)
                }
            }
            .scrollContentBackground(.hidden)
            .background(DDSettingBackdrop(style: settingsStyle))
            // 苹果设置同款：菜单当前值灰色，开关绿色
            .tint(.secondary)
            .navigationTitle("设置")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }.accessibilityIdentifier("settings.done")
                }
            }
            .task { await loadCacheSize() }
        }
    }

    private var settingsList: some View {
        List {
                Section {
                    HStack(spacing: 14) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(LinearGradient(colors: [Color(red: 1, green: 0.18, blue: 0.33), Color(red: 0.98, green: 0.36, blue: 0.48)],
                                                     startPoint: .topLeading, endPoint: .bottomTrailing))
                            Image(systemName: "play.rectangle.fill")
                                .font(.system(size: 26, weight: .semibold)).foregroundStyle(.white)
                        }
                        .frame(width: DYV12Metrics.iconLarge, height: DYV12Metrics.iconLarge)
                        VStack(alignment: .leading, spacing: 3) {
                            Text("抖多").font(.title3.weight(.bold)).foregroundStyle(Color.primary)
                            Text("v\(DDUpdateChecker.currentVersion) · iOS 17 适配 \(DDAdaptation.release)")
                                .font(.caption).foregroundStyle(Color.ddSecondaryLabel)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(.vertical, 4)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets(top: 4, leading: 4, bottom: 4, trailing: 4))
                }

                Section {
                    DDSettingRow(icon: settingsStyle.icon, tint: DDSettingTint.gray, title: "设置样式",
                                 subtitle: settingsStyle.subtitle) {
                        Picker("设置样式", selection: $settingsStyleRaw) {
                            ForEach(DYSettingsV12Style.allCases) { st in Text(st.title).tag(st.rawValue) }
                        }
                        .pickerStyle(.segmented)
                        .frame(width: 186)
                        .accessibilityIdentifier("settings.style")
                    }
                } header: { Text("外观与排序") } footer: {
                    Text("三套样式即时切换，所有开关和分组顺序保持一致。")
                }

                Section {
                    DDSettingRow(icon: "circle.lefthalf.filled", tint: DDSettingTint.gray, title: "外观") {
                        Picker("外观", selection: $appearance) {
                            ForEach(DDAppearance.allCases) { mode in
                                Text(mode.title).tag(mode.rawValue)
                            }
                        }
                        .pickerStyle(.segmented)
                        .frame(width: 192)
                        .accessibilityIdentifier("settings.appearance")
                    }
                    DDSettingRow(icon: "rectangle.3.group.fill", tint: DDSettingTint.gray, title: "界面模式") {
                        Picker("界面模式", selection: $chromeMode) {
                            ForEach(DDChromeMode.availableCases) { m in
                                Label(m.title, systemImage: m.symbol).tag(m.rawValue)
                            }
                        }
                        .labelsHidden()
                        .accessibilityIdentifier("settings.chrome")
                    }
                    DDSettingRow(icon: "arrow.left.arrow.right", tint: DDSettingTint.gray, title: "胶囊靠左",
                                 subtitle: capsuleLeft ? "按钮列和导航胶囊贴在屏幕左缘" : "按钮列和导航胶囊贴在屏幕右缘") {
                        Toggle("胶囊靠左", isOn: $capsuleLeft).labelsHidden().tint(Color(uiColor: .systemGreen))
                            .accessibilityIdentifier("settings.capsuleLeft")
                    }
                    NavigationLink {
                        DYTopBarLayoutScreen()
                    } label: {
                        DDSettingRow(icon: "menubar.rectangle", tint: DDSettingTint.gray, title: "顶栏布局",
                                     subtitle: "自定义顶栏按钮的显示与顺序") { EmptyView() }
                    }
                    .accessibilityIdentifier("settings.topBarLayout")
                    DDSettingRow(icon: "rectangle.landscape.rotate", tint: DDSettingTint.gray, title: "全局横屏",
                                 subtitle: orientationLock == DYOrientationLock.landscape.rawValue
                                    ? "整个软件界面固定横屏；视频页里的「横屏观看」只横当前视频"
                                    : "关闭时跟随设备自动横竖屏") {
                        Toggle("全局横屏", isOn: Binding(
                            get: { orientationLock == DYOrientationLock.landscape.rawValue },
                            set: { on in
                                orientationLock = on ? DYOrientationLock.landscape.rawValue : DYOrientationLock.auto.rawValue
                                DYOrientationLock.set(on ? .landscape : .auto)
                            }))
                            .labelsHidden()
                            .tint(Color(uiColor: .systemGreen))
                            .accessibilityIdentifier("settings.globalLandscape")
                    }
                } header: { Text("界面") }

                if DDChromeMode.isConceptRail(chromeMode) {
                    Section {
                        if chromeMode == DDChromeMode.conceptRail.rawValue {
                            DDSettingRow(icon: "capsule.portrait", tint: DDSettingTint.gray, title: "按钮胶囊",
                                         subtitle: conceptRailGlass ? "上方互动按钮显示玻璃背景" : "上方互动按钮只显示图标") {
                                Toggle("按钮胶囊", isOn: $conceptRailGlass).labelsHidden().tint(Color(uiColor: .systemGreen))
                                    .accessibilityIdentifier("settings.conceptRailGlass")
                            }
                        }
                        NavigationLink {
                            DYNavTintScreen()
                        } label: {
                            DDSettingRow(icon: "paintpalette", tint: DDSettingTint.gray, title: "导航胶囊颜色",
                                         subtitle: (DYNavTint(rawValue: navTint) ?? .black).title) { EmptyView() }
                        }
                        .accessibilityIdentifier("settings.navTint")
                        NavigationLink {
                            DYConceptNavSlotsScreen()
                        } label: {
                            DDSettingRow(icon: "square.grid.3x1.below.line.grid.1x2", tint: DDSettingTint.gray, title: "导航胶囊图标",
                                         subtitle: "自定义下方导航按钮") { EmptyView() }
                        }
                        .accessibilityIdentifier("settings.navSlots")
                        if DYDuoMetrics.isDuoHardware, !capsuleLeft {
                                DDSettingRow(icon: "iphone.gen3", tint: DDSettingTint.gray, title: "外屏菜单对齐时间 / 电池",
                                             subtitle: "外屏横放时，胶囊与状态栏对齐") {
                                    Toggle("外屏菜单对齐时间 / 电池", isOn: $alignOuter).labelsHidden().tint(Color(uiColor: .systemGreen))
                                        .accessibilityIdentifier("settings.duoAlignOuter")
                                }
                                DDSettingRow(icon: "ipad.landscape", tint: DDSettingTint.gray, title: "内屏菜单对齐时间 / 电池",
                                             subtitle: "展开横放时，胶囊与状态栏对齐") {
                                    Toggle("内屏菜单对齐时间 / 电池", isOn: $alignInner).labelsHidden().tint(Color(uiColor: .systemGreen))
                                        .accessibilityIdentifier("settings.duoAlignInner")
                                }
                        }
                    } header: { Text("胶囊") }
                }

                Section {
                    DDSettingRow(icon: "circle.dashed", tint: DDSettingTint.gray, title: "灵动岛进度圈",
                                 subtitle: "沉浸模式、概念模式横屏播放时，进度绕着灵动岛 / 前摄画一圈彩虹") {
                        Toggle("灵动岛进度圈", isOn: $islandRing).labelsHidden().tint(Color(uiColor: .systemGreen))
                            .accessibilityIdentifier("settings.islandRing")
                    }
                    if DYDuoMetrics.isDuoHardware {
                        DDSettingRow(icon: "clock", tint: DDSettingTint.gray, title: "外屏显示时间 / 电池",
                                     subtitle: outerStatusShown ? "合上用外屏时，播放中也一直显示" : "合上用外屏播放时藏起来，画面更干净") {
                            Toggle("外屏显示时间 / 电池", isOn: $outerStatusShown).labelsHidden().tint(Color(uiColor: .systemGreen))
                                .accessibilityIdentifier("settings.duoOuterStatus")
                        }
                    }
                } header: { Text("进度与状态栏") }

                Section {
                    DDSettingRow(icon: "wifi", tint: DDSettingTint.blue, title: "Wi-Fi 清晰度") {
                        Picker("Wi-Fi 清晰度", selection: $wifiQuality) {
                            ForEach(DYVideoQuality.allCases) { Text($0.title).tag($0.rawValue) }
                        }
                        .labelsHidden()
                        .accessibilityIdentifier("settings.quality.wifi")
                    }
                    DDSettingRow(icon: "antenna.radiowaves.left.and.right", tint: DDSettingTint.blue, title: "蜂窝数据清晰度") {
                        Picker("蜂窝数据清晰度", selection: $cellularQuality) {
                            ForEach(DYVideoQuality.allCases) { Text($0.title).tag($0.rawValue) }
                        }
                        .labelsHidden()
                        .accessibilityIdentifier("settings.quality.cellular")
                    }
                } header: { Text("清晰度") } footer: {
                    Text("自动：用这条视频最清晰的一档。选固定清晰度时，没有这一档就用比它低的最近一档。")
                }

                Section {
                    DDSettingRow(icon: "sun.max.fill", tint: DDSettingTint.orange, title: "黑边填充",
                                 subtitle: "没铺满时用封面模糊铺底；关掉为纯黑") {
                        Toggle("黑边填充", isOn: $letterboxBlur).labelsHidden().tint(Color(uiColor: .systemGreen))
                            .accessibilityIdentifier("settings.letterbox")
                    }
                    DDSettingRow(icon: "leaf.fill", tint: DDSettingTint.orange, title: "省电帧率",
                                 subtitle: "划视频的收尾动画最多 60 帧，省电少发热；手指拖动时不受影响") {
                        Toggle("省电帧率", isOn: $cap60).labelsHidden().tint(Color(uiColor: .systemGreen))
                            .accessibilityIdentifier("settings.cap60")
                    }
                    DDSettingRow(icon: "speaker.slash.fill", tint: DDSettingTint.orange, title: "打开时默认静音", subtitle: "不打断正在放的音乐") {
                        Toggle("打开时默认静音", isOn: $launchMuted).labelsHidden().tint(Color(uiColor: .systemGreen))
                            .accessibilityIdentifier("settings.launch.muted")
                    }
                    DDSettingRow(icon: "hand.tap.fill", tint: DDSettingTint.orange, title: "双击打开评论",
                                 subtitle: doubleTapComments
                                    ? "已开启：双击画面打开评论区，双击点赞已关闭，评论键已隐藏"
                                    : "默认关闭：双击画面点赞、保留评论键；开启后改为双击打开评论") {
                        Toggle("双击打开评论", isOn: $doubleTapComments).labelsHidden().tint(Color(uiColor: .systemGreen))
                            .accessibilityIdentifier("settings.doubleTap")
                    }
                    DDSettingRow(icon: "pip.enter", tint: DDSettingTint.orange, title: "离开应用时自动画中画") {
                        Toggle("离开应用时自动画中画", isOn: $autoPiP).labelsHidden().tint(Color(uiColor: .systemGreen))
                            .accessibilityIdentifier("settings.autoPip")
                    }
                } header: { Text("播放") }

                Section {
                    DDSettingRow(icon: "hand.tap.fill", tint: DDSettingTint.blue, title: "全屏单击显示 / 隐藏",
                                 subtitle: fullscreenTapHide ? "横屏全屏时单击画面切换控制层，双击仍点赞" : "关闭后全屏单击仍为暂停 / 继续") {
                        Toggle("全屏单击显示 / 隐藏", isOn: $fullscreenTapHide)
                            .labelsHidden().tint(Color(uiColor: .systemGreen))
                            .accessibilityIdentifier("settings.fullscreen.tapHide")
                    }
                    DDSettingRow(icon: "timer", tint: DDSettingTint.blue, title: "控制层自动隐藏",
                                 subtitle: !fullscreenTapHide ? "需先开启「全屏单击显示 / 隐藏」" : (fullscreenAutoHide ? "无操作约 4 秒后自动淡出，单击随时唤回" : "控制层一直显示，需要单击手动隐藏")) {
                        Toggle("控制层自动隐藏", isOn: $fullscreenAutoHide)
                            .labelsHidden().tint(Color(uiColor: .systemGreen))
                            .disabled(!fullscreenTapHide)
                            .accessibilityIdentifier("settings.fullscreen.autoHide")
                    }
                    DDSettingRow(icon: "slider.horizontal.3", tint: DDSettingTint.blue, title: "进度条样式",
                                 subtitle: fullscreenProgressStyle.detail) {
                        Picker("进度条样式", selection: $fullscreenProgressStyleRaw) {
                            ForEach(DYFullscreenProgressStyle.allCases) { style in
                                Text(style.title).tag(style.rawValue)
                            }
                        }
                        .labelsHidden()
                        .accessibilityIdentifier("settings.fullscreen.progressStyle")
                    }
                } header: { Text("全屏与沉浸") } footer: {
                    Text("全屏控制台包含：退出全屏、更多、评论、倍速、弹幕、静音，以及等宽实时时间与进度条。")
                }

                Section {
                    DDSettingRow(icon: "text.alignleft", tint: DDSettingTint.blue, title: "自动展开文案",
                                 subtitle: captionAutoExpand ? "推荐页短文案直接显示全文，不用再点「展开」" : "文案默认折叠两行，需要时手动点「展开」") {
                        Toggle("自动展开文案", isOn: $captionAutoExpand)
                            .labelsHidden()
                            .tint(Color(uiColor: .systemGreen))
                            .accessibilityIdentifier("settings.captionAutoExpand")
                    }
                    if captionAutoExpand {
                        DDSettingRow(icon: "slider.horizontal.3", tint: DDSettingTint.blue, title: "判断方式",
                                     subtitle: (DYCaptionAutoExpand.Mode(rawValue: captionAutoExpandMode) ?? .smart).title) {
                            Picker("判断方式", selection: $captionAutoExpandMode) {
                                ForEach(DYCaptionAutoExpand.Mode.allCases) { mode in
                                    Text(mode.title).tag(mode.rawValue)
                                }
                            }
                            .labelsHidden()
                            .accessibilityIdentifier("settings.captionAutoExpand.mode")
                        }
                        DDSettingRow(icon: "text.line.last.and.arrowtriangle.forward", tint: DDSettingTint.blue, title: "自动展开上限",
                                     subtitle: DYCaptionAutoExpand.maxLineOptions.first(where: { $0.value == captionAutoExpandMaxLines })?.title ?? "不限行数") {
                            Picker("自动展开上限", selection: $captionAutoExpandMaxLines) {
                                ForEach(DYCaptionAutoExpand.maxLineOptions, id: \.value) { option in
                                    Text(option.title).tag(option.value)
                                }
                            }
                            .labelsHidden()
                            .accessibilityIdentifier("settings.captionAutoExpand.maxLines")
                        }
                    }
                } header: { Text("视频文案") } footer: {
                    VStack(alignment: .leading, spacing: 6) {
                        Text((DYCaptionAutoExpand.Mode(rawValue: captionAutoExpandMode) ?? .smart).detail)
                        Text("「智能避让」会同时参考右侧点赞按钮位置和视频画面下方的真实留白；全屏 / 铺满视频不会被自动展开的文案盖住。手动点「展开」始终显示原生完整高度，不会裁切。")
                    }
                }

                Section {
                    DDSettingRow(icon: "text.bubble.fill", tint: DDSettingTint.orange, title: "显示弹幕") {
                        HStack(spacing: 10) {
                            if danmakuEnabled {
                                DDFoldChevron(expanded: $danmakuExpanded, id: "settings.danmaku.expand")
                            }
                            Toggle("显示弹幕", isOn: $danmakuEnabled).labelsHidden().tint(Color(uiColor: .systemGreen))
                                .accessibilityIdentifier("douyin.danmaku.enabled")
                        }
                    }
                    .contentShape(Rectangle())
                    .onTapGesture { if danmakuEnabled { withAnimation(.snappy(duration: 0.2)) { danmakuExpanded.toggle() } } }
                    if danmakuEnabled, danmakuExpanded {
                        DDSettingRow(icon: "line.3.horizontal.decrease", tint: DDSettingTint.orange, title: "弹幕密度") {
                            Picker("弹幕密度", selection: $density) {
                                ForEach(DYDanmakuPolicy.Density.allCases) { Text($0.title).tag($0.rawValue) }
                            }
                            .labelsHidden()
                            .accessibilityIdentifier("douyin.danmaku.density")
                        }
                        .padding(.leading, 16)
                        DDSettingRow(icon: "rectangle.3.group", tint: DDSettingTint.orange, title: "弹幕位置",
                                     subtitle: (DYDanmakuPolicy.Area(rawValue: danmakuArea) ?? .top).title) {
                            Picker("弹幕位置", selection: $danmakuArea) {
                                ForEach(DYDanmakuPolicy.Area.allCases) { Text($0.title).tag($0.rawValue) }
                            }
                            .labelsHidden()
                            .accessibilityIdentifier("douyin.danmaku.area")
                        }
                        .padding(.leading, 16)
                        if danmakuArea == DYDanmakuPolicy.Area.custom.rawValue {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("上下拖动半透明弹幕带，松手即保存（所有视频通用）")
                                    .font(.caption).foregroundStyle(.secondary)
                                DYDanmakuBandEditor(top: $danmakuCustomTop, height: $danmakuCustomHeight)
                                    .frame(height: 230)
                                    .frame(maxWidth: .infinity)
                            }
                            .padding(.leading, 16)
                            .padding(.vertical, 6)
                            .accessibilityIdentifier("douyin.danmaku.customEditor")
                        }
                        DDSettingRow(icon: "textformat.size", tint: DDSettingTint.orange, title: "弹幕字体大小", subtitle: "\(Int(danmakuFontSize.rounded())) pt") {
                            Slider(value: $danmakuFontSize, in: DYDanmakuStyle.fontSizeRange, step: 1)
                                .frame(width: 150)
                                .accessibilityIdentifier("douyin.danmaku.fontSize")
                        }
                        .padding(.leading, 16)
                        DDSettingRow(icon: "circle.lefthalf.filled", tint: DDSettingTint.orange, title: "弹幕透明度", subtitle: "\(Int((danmakuOpacity * 100).rounded()))%") {
                            Slider(value: $danmakuOpacity, in: DYDanmakuStyle.opacityRange, step: 0.05)
                                .frame(width: 150)
                                .accessibilityIdentifier("douyin.danmaku.opacity")
                        }
                        .padding(.leading, 16)
                    }
                    DDSettingRow(icon: "character.bubble", tint: DDSettingTint.orange, title: "「弹」按钮",
                                 subtitle: "在博主名上方显示发弹幕快捷按钮") {
                        Toggle("「弹」按钮", isOn: $danmakuEntryOn).labelsHidden().tint(Color(uiColor: .systemGreen))
                            .accessibilityIdentifier("settings.danmakuEntry")
                    }
                } header: { Text("弹幕") }

                Section {
                    DDSettingRow(icon: "hand.draw.fill", tint: DDSettingTint.orange, title: "双指手势",
                                 subtitle: twoFingerExpanded ? nil : "上下左右四个方向可分别设置") {
                        DDFoldChevron(expanded: $twoFingerExpanded, id: "settings.twoFinger.expand")
                    }
                    .contentShape(Rectangle())
                    .onTapGesture { withAnimation(.snappy(duration: 0.2)) { twoFingerExpanded.toggle() } }
                    if twoFingerExpanded {
                        DYTwoFingerSettingRow(dir: .up, symbol: "arrow.up", title: "双指上滑").padding(.leading, 16)
                        DYTwoFingerSettingRow(dir: .down, symbol: "arrow.down", title: "双指下滑").padding(.leading, 16)
                        DYTwoFingerSettingRow(dir: .left, symbol: "arrow.left", title: "双指左滑").padding(.leading, 16)
                        DYTwoFingerSettingRow(dir: .right, symbol: "arrow.right", title: "双指右滑").padding(.leading, 16)
                    }
                } header: { Text("手势") } footer: {
                    Text("在首页用两根手指滑动时触发。默认：上滑作者主页，下滑进出沉浸，左右滑切换分类。")
                }

                Section {
                    NavigationLink {
                        DYHashtagFilterScreen(currentTags: [], embedded: true)
                    } label: {
                        DDSettingRow(icon: "eye.slash.fill", tint: DDSettingTint.blue, title: "按关键词屏蔽视频") {
                            let n = DYHashtagFilter(rawValue: blockedHashtags).tags.count
                            Text(n == 0 ? "未设置" : "已屏蔽 \(n) 个").font(.subheadline).foregroundStyle(Color.ddSecondaryLabel)
                        }
                    }
                    .accessibilityIdentifier("douyin.hashtags.manage")
                    DDSettingRow(icon: "rectangle.landscape.rotate", tint: DDSettingTint.blue, title: "横屏时只放横屏内容", subtitle: "横着拿或展开大屏时") {
                        Toggle("横屏时只放横屏内容", isOn: $landscapeOnly).labelsHidden().tint(Color(uiColor: .systemGreen))
                            .accessibilityIdentifier("douyin.landscape.only")
                    }
                    DDSettingRow(icon: "rectangle.portrait.fill", tint: DDSettingTint.blue, title: "竖屏时固定 70% 竖屏视频", subtitle: "关掉按抖音推荐原顺序") {
                        Toggle("竖屏时固定 70% 竖屏视频", isOn: $portraitMix).labelsHidden().tint(Color(uiColor: .systemGreen))
                            .accessibilityIdentifier("settings.portrait.mix")
                    }
                    DDSettingRow(icon: "dot.radiowaves.left.and.right", tint: DDSettingTint.blue, title: "推荐里插入直播间") {
                        Toggle("推荐里插入直播间", isOn: $feedLive).labelsHidden().tint(Color(uiColor: .systemGreen))
                            .accessibilityIdentifier("settings.feed.live")
                    }
                    DDSettingRow(icon: "megaphone.fill", tint: DDSettingTint.blue, title: "推荐里显示广告") {
                        Toggle("推荐里显示广告", isOn: $feedAds).labelsHidden().tint(Color(uiColor: .systemGreen))
                            .accessibilityIdentifier("settings.feed.ads")
                    }
                    DDSettingRow(icon: "cart.fill", tint: DDSettingTint.blue, title: "显示视频商品", subtitle: "带货视频上的小黄车") {
                        Toggle("显示视频商品（小黄车）", isOn: $feedProduct).labelsHidden().tint(Color(uiColor: .systemGreen))
                            .accessibilityIdentifier("settings.feed.product")
                    }
                } header: { Text("推荐") }

                Section {
                    DDSettingRow(icon: "bell.badge.fill", tint: DDSettingTint.red, title: "应用内私信通知", subtitle: "App 内收到私信时顶部弹横幅") {
                        Toggle("应用内私信通知", isOn: $dmNotifications).labelsHidden().tint(Color(uiColor: .systemGreen))
                            .accessibilityIdentifier("settings.dm.notify")
                    }
                    NavigationLink {
                        DYStreakSettingsScreen()
                    } label: {
                        DDSettingRow(icon: "flame.fill", tint: DDSettingTint.orange, title: "自动续火花",
                                     subtitle: "每天检查一次，今天还没聊过的会话才发") {
                            EmptyView()
                        }
                    }
                    .accessibilityIdentifier("settings.streak")
                } header: { Text("私信") }

                Section {
                    NavigationLink {
                        DYOfflineDownloadScreen(candidateSource: offlineCandidateSource, interactionBridge: offlineInteractionBridge)
                    } label: {
                        DDSettingRow(icon: "tray.and.arrow.down.fill", tint: DDSettingTint.green, title: "离线视频") { EmptyView() }
                    }
                    .accessibilityIdentifier("settings.cache.offline")
                    NavigationLink {
                        DYStorageScreen(onCleared: onCacheCleared)
                    } label: {
                        DDSettingRow(icon: "externaldrive.fill", tint: DDSettingTint.green, title: "储存空间", subtitle: "视频缓存、离线视频") {
                            if let cacheBytes {
                                Text(ByteCountFormatter.string(fromByteCount: cacheBytes, countStyle: .file))
                                    .font(.subheadline.monospacedDigit()).foregroundStyle(Color.ddSecondaryLabel)
                            } else {
                                ProgressView().controlSize(.small)
                            }
                        }
                    }
                    .accessibilityIdentifier("settings.storage")
                } header: { Text("存储") }

                Section {
                    NavigationLink {
                        DDAboutScreen()
                    } label: {
                        DDSettingRow(icon: "info.circle.fill", tint: DDSettingTint.gray, title: "关于抖多") {
                            Text("v\(DDUpdateChecker.currentVersion) · 适配 \(DDAdaptation.release)")
                                .font(.subheadline.monospacedDigit()).foregroundStyle(Color.ddSecondaryLabel)
                        }
                    }
                    .accessibilityIdentifier("douyin.about.entry")
                } header: { Text("关于") }
        }
    }

    /// 只算缓存（视频 + 离线 + 图片 + 网页数据），不含 App 本体
    private func loadCacheSize() async {
        guard let u = try? await DYStorageFiles.shared.scan() else { return }
        cacheBytes = [.video, .offline, .images, .web].reduce(Int64(0)) { $0 + (u.categories[$1] ?? 0) }
    }
}

/// v11 设置页背景：深邃渐变 + 顶部一点暖光，分组卡片保持系统 insetGrouped 的圆角
private struct DDSettingBackdrop: View {
    @Environment(\.colorScheme) private var scheme
    var style: DYSettingsV12Style = .glass
    var body: some View {
        ZStack {
            Color(uiColor: .systemGroupedBackground)
            switch style {
            case .glass:
                Group {
                    LinearGradient(colors: scheme == .dark
                                   ? [Color(red: 0.10, green: 0.09, blue: 0.13), Color(red: 0.04, green: 0.04, blue: 0.055), Color(red: 0.02, green: 0.02, blue: 0.03)]
                                   : [Color(red: 0.96, green: 0.97, blue: 1.0), Color(red: 0.95, green: 0.95, blue: 0.97)],
                                   startPoint: .top, endPoint: .bottom)
                    RadialGradient(colors: [Color(red: 1, green: 0.17, blue: 0.33).opacity(scheme == .dark ? 0.12 : 0.06), .clear],
                                   center: .topTrailing, startRadius: 10, endRadius: 420)
                }
            case .minimal:
                LinearGradient(colors: scheme == .dark
                               ? [Color(red: 0.075, green: 0.075, blue: 0.085), Color(red: 0.045, green: 0.045, blue: 0.052)]
                               : [Color(red: 0.97, green: 0.97, blue: 0.98), Color(red: 0.94, green: 0.94, blue: 0.955)],
                               startPoint: .top, endPoint: .bottom)
            case .dashboard:
                Group {
                    LinearGradient(colors: scheme == .dark
                                   ? [Color(red: 0.12, green: 0.10, blue: 0.14), Color(red: 0.055, green: 0.05, blue: 0.075), Color(red: 0.025, green: 0.025, blue: 0.035)]
                                   : [Color(red: 0.97, green: 0.96, blue: 1.0), Color(red: 0.94, green: 0.95, blue: 0.98)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing)
                    RadialGradient(colors: [DYV12Palette.accent.opacity(scheme == .dark ? 0.2 : 0.09), .clear],
                                   center: .topTrailing, startRadius: 10, endRadius: 520)
                    RadialGradient(colors: [Color(red: 0.22, green: 0.55, blue: 1.0).opacity(scheme == .dark ? 0.1 : 0.05), .clear],
                                   center: .bottomLeading, startRadius: 20, endRadius: 430)
                }
            }
        }
        .ignoresSafeArea()
    }
}

/// 设置图标块只用这 5 个系统色（苹果设置同款），按分组定色，不一行一个色
enum DDSettingTint {
    static let gray = Color(uiColor: .systemGray)
    static let blue = Color(uiColor: .systemBlue)
    static let orange = Color(uiColor: .systemOrange)
    static let green = Color(uiColor: .systemGreen)
    static let red = Color(uiColor: .systemRed)
}

/// 设置行：苹果「设置」同款 29pt 渐变圆角图标块（白图标）+ 标题 / 小字说明 + 右侧控件（与 GuoDuo 同款）。
/// `tint` 只传 DDSettingTint 这 5 个色，同一分组用同一色。
struct DDSettingRow<Trailing: View>: View {
    let icon: String
    let tint: Color
    let title: String
    var subtitle: String? = nil
    @ViewBuilder var trailing: () -> Trailing

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(.white)
                .frame(width: DYV12Metrics.iconRegular, height: DYV12Metrics.iconRegular)
                .background(tint.gradient, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.body).foregroundStyle(.primary).layoutPriority(1)
                if let subtitle { Text(subtitle).font(.footnote).foregroundStyle(Color.ddSecondaryLabel) }
            }
            Spacer(minLength: 8)
            trailing()
        }
        .padding(.vertical, 2)
    }
}

/// 折叠行右侧的展开箭头：收起朝右，展开朝下
struct DDFoldChevron: View {
    @Binding var expanded: Bool
    let id: String
    var body: some View {
        Button { withAnimation(.snappy(duration: 0.2)) { expanded.toggle() } } label: {
            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Color.ddTertiaryLabel)
                .rotationEffect(.degrees(expanded ? 90 : 0))
                .frame(width: 28, height: 28)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(expanded ? "收起" : "展开")
        .accessibilityIdentifier(id)
    }
}

/// 关于：版本、本版更新内容、开源仓库
struct DDAboutScreen: View {
    @Environment(\.appTheme) private var theme
    @Environment(\.colorScheme) private var scheme
    @Environment(\.openURL) private var openURL
    @State private var showNotes = false
    @State private var showAdaptNotes = false
    private var accent: Color { theme.accent.color(for: scheme) }

    var body: some View {
        List {
            Section {
                VStack(spacing: 8) {
                    Image("FamilyDouDuo").resizable().scaledToFill()
                        .frame(width: 72, height: 72)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    Text("抖多").font(.title2.weight(.bold))
                    Text("版本 \(DDAppVersion.display)")
                        .font(.footnote.monospacedDigit()).foregroundStyle(Color.ddSecondaryLabel)
                        .accessibilityIdentifier("douyin.about.version")
                    // 原版版本号没动（3.1.0 / 159），这里单独标出 iOS 17 适配版进度，避免和官方原版混淆
                    HStack(spacing: 5) {
                        Image(systemName: "wrench.adjustable.fill").font(.system(size: 9, weight: .bold))
                        Text("iOS 17 适配版 · \(DDAdaptation.release)")
                            .font(.system(size: 11, weight: .semibold))
                    }
                    .foregroundStyle(accent)
                    .padding(.horizontal, 9).padding(.vertical, 4)
                    .background(Capsule().fill(accent.opacity(0.14)))
                    .accessibilityIdentifier("douyin.about.adaptation")
                }
                .frame(maxWidth: .infinity).padding(.vertical, 8)
                .listRowBackground(Color.clear)
            }
            // 区分原版与适配版：版本号 / 仓库 / 来源
            Section {
                HStack(spacing: 12) {
                    Text("原版").font(.subheadline).foregroundStyle(.primary)
                    Spacer(minLength: 8)
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("抖多 \(DDAppVersion.display)").font(.subheadline.monospacedDigit()).foregroundStyle(.primary)
                        Text(DDAdaptation.upstreamRepo).font(.caption2.monospaced()).foregroundStyle(Color.ddSecondaryLabel)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("douyin.about.upstream")
                HStack(spacing: 12) {
                    Text("本适配版").font(.subheadline).foregroundStyle(.primary)
                    Spacer(minLength: 8)
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("适配 \(DDAdaptation.release) · iOS 17.0 起").font(.subheadline).foregroundStyle(.primary)
                        Text(DDAdaptation.repo).font(.caption2.monospaced()).foregroundStyle(Color.ddSecondaryLabel)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("douyin.about.adapted")
            } header: { Text("版本信息") } footer: {
                Text("本包是非官方的 iOS 17 适配版：在原版 \(DDAppVersion.display) 基础上做了向下兼容和体验调整。版本号沿用原版未改，适配进度用单独的 \(DDAdaptation.release) 标记。")
            }
            Section {
                Button { showNotes = true } label: {
                    DDSettingRow(icon: "sparkles", tint: DDSettingTint.blue, title: "原版更新内容",
                                 subtitle: "原版 \(DDUpdateChecker.currentVersion) 的官方更新说明") { link }
                }
                .accessibilityIdentifier("douyin.about.notes")
                Button { showAdaptNotes = true } label: {
                    DDSettingRow(icon: "wrench.adjustable", tint: DDSettingTint.blue, title: "适配更新记录",
                                 subtitle: "iOS 17 适配版 v1 – \(DDAdaptation.release) 改了什么") { link }
                }
                .accessibilityIdentifier("douyin.about.adaptNotes")
                Button { openURL(DDUpdateChecker.repoURL) } label: {
                    DDSettingRow(icon: "chevron.left.forwardslash.chevron.right", tint: DDSettingTint.gray, title: "原版开源仓库",
                                 subtitle: DDUpdateChecker.repo) { link }
                }
                .accessibilityIdentifier("douyin.about")
                Button { openURL(DDAdaptation.repoURL) } label: {
                    DDSettingRow(icon: "chevron.left.forwardslash.chevron.right", tint: DDSettingTint.gray, title: "适配版开源仓库",
                                 subtitle: DDAdaptation.repo) { link }
                }
                .accessibilityIdentifier("douyin.about.adaptRepo")
            } header: { Text("版本") }
        }
        .scrollContentBackground(.hidden)
        .background(Color(uiColor: .systemGroupedBackground))
        .navigationTitle("关于")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showNotes) {
            DDReleaseNotesSheet(mode: .whatsNew(DDUpdateChecker.currentVersion))
        }
        .sheet(isPresented: $showAdaptNotes) {
            NavigationStack {
                ScrollView {
                    Text(DDAdaptation.notes)
                        .font(.footnote)
                        .foregroundStyle(.primary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(18)
                        .textSelection(.enabled)
                }
                .navigationTitle("适配更新记录 \(DDAdaptation.release)")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("完成") { showAdaptNotes = false }
                    }
                }
            }
            .presentationDetents([.medium, .large])
            .presentationCornerRadius(20)
        }
    }

    private var link: some View {
        Image(systemName: "arrow.up.right").font(.caption.weight(.semibold)).foregroundStyle(Color.ddTertiaryLabel)
    }
}

/// 「更多」菜单里的设置入口：点一下打开完整设置页（不再是层层子菜单）。
struct DYSettingsButton: View {
    @Environment(\.dyOpenSettings) private var open
    var body: some View {
        if let open {
            Button("设置", systemImage: "gearshape") { open() }
                .accessibilityIdentifier("douyin.settings")
        }
    }
}

extension EnvironmentValues {
    @Entry var dyOpenSettings: (() -> Void)? = nil
}


/// 双指手势设置行：一个方向一行，选这个方向触发的动作（存 UserDefaults，首页下次手势起生效）。
private struct DYTwoFingerSettingRow: View {
    let dir: DYTwoFingerSwipe.Direction
    let symbol: String
    let title: String
    @AppStorage private var choice: String

    init(dir: DYTwoFingerSwipe.Direction, symbol: String, title: String) {
        self.dir = dir
        self.symbol = symbol
        self.title = title
        _choice = AppStorage(wrappedValue: DYTwoFingerSwipe.Choice.standard.rawValue, DYTwoFingerSwipe.storageKey(dir))
    }

    var body: some View {
        DDSettingRow(icon: symbol, tint: DDSettingTint.orange, title: title) {
            Picker(title, selection: $choice) {
                ForEach(DYTwoFingerSwipe.Choice.allCases) { c in
                    Text(c.title).tag(c.rawValue)
                }
            }
            .labelsHidden()
            .accessibilityIdentifier("settings.twoFinger.\(dir)")
        }
    }
}


/// 弹幕「自定义」位置编辑：一个小手机屏幕示意，直接手指拖动半透明弹幕带上下移动
private struct DYDanmakuBandEditor: View {
    @Binding var top: Double
    @Binding var height: Double
    @State private var dragStart: Double?

    var body: some View {
        GeometryReader { g in
            let w: CGFloat = 132
            let h: CGFloat = g.size.height
            let bandH = max(18, CGFloat(height) * h)
            let y = CGFloat(top) * h
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(LinearGradient(colors: [Color(red: 0.36, green: 0.40, blue: 0.36), Color(red: 0.80, green: 0.76, blue: 0.66)],
                                         startPoint: .top, endPoint: .bottom))
                    .overlay(alignment: .top) {
                        Capsule().fill(.white.opacity(0.55)).frame(width: 34, height: 5).padding(.top, 7)
                    }
                    .overlay(alignment: .bottom) {
                        VStack(alignment: .leading, spacing: 4) {
                            Capsule().fill(.white.opacity(0.85)).frame(width: 36, height: 8)
                            Capsule().fill(.white.opacity(0.5)).frame(width: 70, height: 6)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(10)
                    }
                // 弹幕带
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(Color(red: 1.0, green: 0.23, blue: 0.34).opacity(0.22))
                        .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .stroke(Color(red: 1.0, green: 0.23, blue: 0.34), lineWidth: 1.2))
                    VStack(alignment: .leading, spacing: 3) {
                        ForEach(0..<2, id: \.self) { i in
                            Capsule().fill(.white.opacity(0.92)).frame(width: i == 0 ? 78 : 56, height: 7)
                                .offset(x: i == 0 ? 8 : 26)
                        }
                    }
                    .padding(.horizontal, 6)
                    Image(systemName: "arrow.up.and.down")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 22, height: 22)
                        .background(Circle().fill(Color(red: 1.0, green: 0.23, blue: 0.34)))
                        .frame(maxWidth: .infinity, alignment: .trailing)
                        .padding(.trailing, 5)
                }
                .frame(width: w - 14, height: bandH)
                .offset(x: 7, y: y)
                .contentShape(Rectangle())
                .gesture(DragGesture(minimumDistance: 0)
                    .onChanged { v in
                        if dragStart == nil { dragStart = top }
                        let start = dragStart ?? top
                        let candidate = start + Double(v.translation.height / max(h, 1))
                        top = min(max(candidate, 0.02), max(0.02, 1 - height - 0.03))
                    }
                    .onEnded { _ in dragStart = nil })
                .accessibilityIdentifier("douyin.danmaku.customBand")
            }
            .frame(width: w, height: h)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
        }
    }
}


// MARK: - v9 自定义顶栏布局

private struct DYTopBarLayoutScreen: View {
    @AppStorage(DYTopBarLayout.key) private var raw = DYTopBarLayout.defaultRaw
    @State private var left: [String] = DYTopBarLayout.leftAll
    @State private var right: [String] = DYTopBarLayout.rightAll
    @State private var hidden: Set<String> = []
    @State private var loaded = false
    @State private var editMode: EditMode = .active

    var body: some View {
        List {
            Section {
                ForEach(left, id: \.self) { id in row(id) }
                    .onMove { from, to in left.move(fromOffsets: from, toOffset: to); save() }
            } header: { Text("左侧") } footer: { Text("长按右侧排序按钮拖动调整顺序；关闭开关隐藏该项（全部隐藏时自动保留「推荐」）。") }

            Section {
                ForEach(right, id: \.self) { id in row(id) }
                    .onMove { from, to in right.move(fromOffsets: from, toOffset: to); save() }
            } header: { Text("右侧") }

            Section {
                Button("恢复默认") {
                    left = DYTopBarLayout.leftAll
                    right = DYTopBarLayout.rightAll
                    hidden = []
                    save()
                }
                .accessibilityIdentifier("settings.topBarLayout.reset")
            }
        }
        .environment(\.editMode, $editMode)
        .navigationTitle("顶栏布局")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            guard !loaded else { return }
            let p = DYTopBarLayout.parse(raw)
            left = p.left; right = p.right; hidden = p.hidden; loaded = true
        }
    }

    private func row(_ id: String) -> some View {
        Toggle(isOn: Binding(get: { !hidden.contains(id) }, set: { on in
            if on { hidden.remove(id) } else { hidden.insert(id) }
            save()
        })) {
            Label(DYTopBarLayout.titles[id] ?? id, systemImage: DYTopBarLayout.icons[id] ?? "circle")
        }
        .accessibilityIdentifier("settings.topBarLayout.\(id)")
    }

    private func save() {
        raw = DYTopBarLayout.encode(left: left, right: right, hidden: hidden)
    }
}
