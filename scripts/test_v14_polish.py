#!/usr/bin/env python3
"""v14 / build163 静态回归：全屏交互、菜单精简、布局对齐、性能与私信隐私开关。"""
import pathlib, unittest
ROOT = pathlib.Path(__file__).resolve().parents[1]
SRC = ROOT / "DouDuo"
def read(n): return (SRC / n).read_text()
FULL = read("DYFullscreenChrome.swift")
FEED = read("DouyinFeedView.swift")
MORE = read("DYMoreBubble.swift")
EXTRAS = read("DouyinExtras.swift")
SEARCH = read("DYSearchPresentation.swift")
SETTINGS = read("DYSettingsScreen.swift")
PLAYER = read("ShortVideoPlayer.swift")
GESTURE = read("PlayerGestureView.swift")
LANDSCAPE = read("DYLiveLandscape.swift")
FIT = read("DYVideoFit.swift")
RAIL = read("DYRailCapsule.swift")
NATIVE = read("DYNativeIM.swift")
MESSAGES = read("DouyinMessages.swift")
PIP = read("DYPictureInPicture.swift")
PROJECT = (ROOT / "project.yml").read_text()

class V14(unittest.TestCase):
    def test_fullscreen_entry_in_glass_rail_for_video(self):
        i = FEED.index("private func railSlots(_ fg: Color)")
        j = FEED.index("private func rateTitle", i)
        block = FEED[i:j]
        # v15：全屏入口移出圆钮列，改放右下角独立玻璃圆钮，进度环套在按钮外圈
        self.assertNotIn("douyin.video.landscape.enter", block)
        self.assertIn("landscapeFloatingButton(fg)", FEED)
        self.assertIn("DDRailProgressRing(show: isCurrent, fg: fg)", FEED)
        self.assertIn("arrow.up.left.and.arrow.down.right", FEED)
        self.assertIn("style: .glass", FEED)
        self.assertNotIn("DYCircleRailColumn(slots: railSlots(fg), blocksTap: { boost.blocksTap }, boost: boost, style: .plain)", FEED)

    def test_rotation_fullscreen(self):
        self.assertIn("enteredByRotation", LANDSCAPE)
        self.assertIn("func enter(byRotation: Bool = false)", LANDSCAPE)
        self.assertIn("exitIfEnteredByRotation", LANDSCAPE)
        self.assertIn("DYVideoRotationFullscreenObserver", PLAYER)
        self.assertIn("orientationDidChangeNotification", PLAYER)
        self.assertIn("allowRotationFullscreen: item.images.isEmpty", FEED)

    def test_fullscreen_tap_pause_and_badge(self):
        g = PLAYER[PLAYER.index("PlayerGestureView("):PLAYER.index("PlayerGestureView(") + 900]
        self.assertIn("togglePlay()", g)
        self.assertIn("onLandscapeSingleTap()", g)
        self.assertIn("guard !fullscreenLandscape else { return }", PLAYER)
        self.assertIn("allowsDoubleTap = true", GESTURE)
        self.assertIn("allowsDoubleTap: !fullscreenLandscape", PLAYER)
        self.assertIn("struct DYPlaybackCenterBadge", PLAYER)
        self.assertIn("DYPlaybackCenterBadge(visible:", PLAYER)
        self.assertIn("if seeking && !fullscreenLandscape", PLAYER)

    def test_seek_preview_cleanup_and_clamp(self):
        self.assertIn("private func cancelSeekPreview()", PLAYER)
        self.assertNotIn("private func cancelSeekPreview() {}", PLAYER)
        self.assertIn("imgGen?.cancelAllCGImageGeneration()\n        seeking = false\n        previewImage = nil\n        seekDelta = 0", PLAYER)
        self.assertIn("let clamped = max(0, min(target.isFinite ? target : 0, upper))", PLAYER)
        self.assertIn("DDNowPlaying.note(id, clamped, owner: playbackID)", PLAYER)
        self.assertIn(".onChange(of: fullscreenLandscape) { _, _ in cancelSeekPreview() }", PLAYER)
        self.assertIn("let pos = max(0, min(rawPos.isFinite ? rawPos : 0, upper))", PLAYER)

    def test_fullscreen_chrome_safe_area_and_rate_strip(self):
        self.assertIn("dyResolvedFullscreenInsets", FULL)
        self.assertIn(".padding(.leading, safeInsets.leading + 24)", FULL)
        self.assertIn(".padding(.top, safeInsets.top + 20)", FULL)
        self.assertIn(".padding(.bottom, safeInsets.bottom + 24)", FULL)
        self.assertIn("struct DYFullscreenRateStrip", FULL)
        self.assertIn("ratePickerOpen.toggle()", FULL)
        self.assertIn("showsSpeed: showsSpeed, compact: compact", FULL)
        self.assertIn("abs(dx) >= 6, abs(dx) > abs(dy)", FULL)
        self.assertIn("guard dragFraction != nil else { return }", FULL)
        self.assertIn("TimelineView(.periodic", FULL)
        self.assertIn("if active, dragFraction == nil, scrubTime == nil", FULL)
        self.assertIn("accessibilityReduceMotion", FULL)

    def test_fullscreen_more_items_and_compact_sheet(self):
        i = FEED.index("private var fullscreenMoreItems")
        j = FEED.index("private var sleepTimerTitle", i)
        block = FEED[i:j]
        for hidden in ("douyin.more.search", "douyin.dislike", "douyin.immersive", "douyin.quick.muted", "douyin.danmaku.open", "douyin.quick.speed"):
            self.assertIn(f'"{hidden}"', block)
        self.assertIn("douyin.fullscreen.loop", block)
        self.assertIn("douyin.fullscreen.sleep", block)
        self.assertIn("douyin.fullscreen.pip", block)
        self.assertIn("DYFullscreenMoreLayer(items: fullscreenMoreItems", FEED)
        self.assertIn("var showsSpeed = true", MORE)
        self.assertIn("var compact = false", MORE)
        self.assertIn("if showsSpeed, speedItem != nil", MORE)
        self.assertIn("showMoreSheet && !videoLandscape.active", FEED)
        self.assertIn("DYFullscreenMenuState.shared.blocksPaging = shown && videoLandscape.active", FEED)
        self.assertIn("if compact {", MORE)
        self.assertIn("Color(red: 0.075, green: 0.075, blue: 0.085).opacity(0.97)", MORE)
        self.assertIn("compact ? 4 : 3", MORE)

    def test_sleep_timer_and_manual_pip(self):
        self.assertIn("private func cycleSleepTimer()", FEED)
        self.assertIn("dyRequestPause", PLAYER)
        self.assertIn("dyRequestPiP", PLAYER)
        self.assertIn("func startManual(onUnavailable: @escaping () -> Void)", PIP)
        self.assertIn("requestManualPiP()", PLAYER)
        self.assertIn("画中画不可用", PLAYER)
        self.assertIn("loopSingle ? nil : (autoNext ? onEnded : nil)", FEED)

    def test_fill_width_default_off(self):
        self.assertIn("static let defaultFillWidth = false", FIT)
        self.assertNotIn("@AppStorage(DYVideoFit.preferenceKey) private var autoFit = true", FEED)
        self.assertNotIn("@AppStorage(DYVideoFit.preferenceKey) var autoFit = true", FEED)

    def test_profile_stats_centered_and_circle_back(self):
        self.assertIn("VStack(alignment: .center, spacing: 3)", EXTRAS)
        self.assertIn(".frame(maxWidth: .infinity)\n        .multilineTextAlignment(.center)", EXTRAS)
        self.assertIn("HStack(alignment: .top, spacing: 4)", EXTRAS)
        self.assertIn("DYToolbarCircleButton", SEARCH)
        self.assertIn("douyin.search.back", SEARCH)
        self.assertIn(".dyVerticalPreferred()", EXTRAS)
        self.assertNotIn("Button(\"返回\", systemImage: \"chevron.backward\", action: onBack)", SEARCH)

    def test_search_alignment_and_chip_reset(self):
        self.assertIn("ScrollViewReader { proxy in", SEARCH)
        self.assertIn("dy-search-chip-all", SEARCH)
        self.assertIn("resetChipScroll(proxy)", SEARCH)
        self.assertIn(".contentMargins(.horizontal, 0, for: .scrollContent)", SEARCH)
        self.assertIn("DYSearchResults(model: model, onOpen: { i in openVideo(model, i) })\n                    .padding(.horizontal, 16)", EXTRAS)
        self.assertIn("DYSearchResults(model: model, onOpen: { i in openVideo(model, i) })\n                .padding(.horizontal, 16)", EXTRAS)
        self.assertIn(".padding(.horizontal, 16)\n            DYSearchFooter", SEARCH)

    def test_privacy_toggles_default_off(self):
        for key in ("hideReadReceiptKey", "hideTypingKey", "hideOnlineKey"):
            self.assertIn(key, NATIVE)
        self.assertIn('static let hideReadReceiptKey = "dy_privacy_single_read_receipt_v1"', NATIVE)
        self.assertIn('static let hideTypingKey = "dy_privacy_hide_typing_v1"', NATIVE)
        self.assertIn('static let hideOnlineKey = "dy_privacy_hide_online_v1"', NATIVE)
        for title, subtitle in (
            ("单向已读回执", "开启后对方不会收到已读提醒"),
            ("屏蔽输入状态回报", "开启后对方不会显示您正在输入提示"),
            ("禁用上传在线状态", "仅在未发送消息时生效"),
        ):
            self.assertIn(f'title: "{title}"', SETTINGS)
            self.assertIn(f'subtitle: "{subtitle}"', SETTINGS)
        self.assertIn("private var hideReadReceipt = false", SETTINGS)
        self.assertIn("private var hideTyping = false", SETTINGS)
        self.assertIn("private var hideOnline = false", SETTINGS)

    def test_privacy_hooks(self):
        self.assertIn("if DYMessagingPrivacy.hideReadReceipt", NATIVE)
        self.assertIn("DDNATIVEIM mark-read skipped privacy=1", NATIVE)
        self.assertIn("DDNATIVECHAT mark-read skipped privacy=1", MESSAGES)
        self.assertIn("DDNATIVECHAT mark-read web skipped privacy=1", MESSAGES)
        self.assertIn("window.__ddPrivacyHooked", MESSAGES)
        self.assertIn("DDPrivacy blocked fetch", MESSAGES)
        self.assertIn("DDPrivacy blocked xhr", MESSAGES)
        self.assertIn("static func applyPrivacy(_ web: WKWebView) async", MESSAGES)
        self.assertIn("await applyPrivacy(web)", MESSAGES)
        self.assertIn("DDPRIVACY apply read=", MESSAGES)

    def test_animation_and_perf_flags(self):
        self.assertIn("reduceMotion ? nil :", FEED)
        self.assertIn("CADisableMinimumFrameDurationOnPhone: true", PROJECT)
        self.assertIn('CURRENT_PROJECT_VERSION: "164"', PROJECT)
        self.assertIn('static let release = "v15"', SETTINGS)
        self.assertIn("v15 合并官方 3.1.1", SETTINGS)

if __name__ == "__main__":
    unittest.main()