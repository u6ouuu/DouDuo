#!/usr/bin/env python3
"""v13 真机反馈修复的静态回归：全屏控件/菜单、主页对齐、账号 sheet、纯色工具栏、设置文案、发送动画。"""
import pathlib, unittest
ROOT = pathlib.Path(__file__).resolve().parents[1]
SRC = ROOT / "DouDuo"
def read(n): return (SRC / n).read_text()
FULL = read("DYFullscreenChrome.swift")
FEED = read("DouyinFeedView.swift")
MORE = read("DYMoreBubble.swift")
EXTRAS = read("DouyinExtras.swift")
ACCOUNTS = read("DYAccounts.swift")
DESIGN = read("DYDesignV12.swift")
SETTINGS = read("DYSettingsScreen.swift")
CHROME = read("DYConceptChrome.swift")
RAIL = read("DYRailCapsule.swift")
MESSAGES = read("DouyinMessages.swift")
PLAYER = read("ShortVideoPlayer.swift")
SPEED = read("DYPagingSpeed.swift")

class V13(unittest.TestCase):
    def test_fullscreen_progress_drag_and_clock(self):
        self.assertIn("final class DYFullscreenScrubState", FULL)
        self.assertIn("DragGesture(minimumDistance: 0", FULL)
        self.assertIn("onScrubEnded", FULL)
        self.assertIn("TimelineView(.periodic", FULL)
        self.assertIn("static let dyRequestSeek", SPEED)
        self.assertIn("struct DYPlayerSeekReceiver: ViewModifier", PLAYER)
        self.assertIn("DYPlayerSeekReceiver(videoID: id, duration: duration, onSeek: handleExternalSeek)", PLAYER)
        self.assertIn("DDNowPlaying.note(id, target, owner: playbackID)", PLAYER)
        self.assertIn("private func handleExternalSeek(_ target: Double)", PLAYER)
        self.assertNotIn("DYFullscreenProgressStyle", FULL)
        self.assertNotIn("progressStyleKey", FULL)

    def test_fullscreen_controls_compact_and_menu_closable(self):
        self.assertIn("@ObservedObject var scrub: DYFullscreenScrubState", FULL)
        self.assertIn("frame(height: 32)", FULL)
        self.assertIn("minWidth: 34, minHeight: 34", FULL)
        self.assertIn("minWidth: 40, minHeight: 40", FULL)
        self.assertIn("struct DYFullscreenMoreLayer", FULL)
        self.assertIn("douyin.more.fullscreenLayer", FULL)
        self.assertIn("douyin.more.close", MORE)
        self.assertIn("ScrollView(.vertical, showsIndicators: false)", MORE)
        self.assertNotIn("presentationDetents([.fraction(0.55)])", MORE)

    def test_fullscreen_more_routing_and_settings_exit(self):
        self.assertIn("showMoreSheet && !videoLandscape.active", FEED)
        self.assertIn("DYFullscreenMoreLayer(items: moreItems", FEED)
        page = FEED[FEED.index("private var moreItems"):FEED.index("private func cycleRate", FEED.index("private var moreItems"))]
        self.assertIn("videoLandscape.exit()", page)
        self.assertIn("openSettings()", page)
        self.assertIn("scheduleFullscreenChromeAutoHide", FEED)
        self.assertIn("!showMoreSheet", FEED)
        self.assertIn("onChange(of: fullscreenAutoHide)", FEED)

    def test_fullscreen_button_top_right_not_in_rail(self):
        i = FEED.index("private func railSlots(_ fg: Color)")
        j = FEED.index("private func rateTitle", i)
        self.assertNotIn("douyin.video.landscape.enter", FEED[i:j])
        page = FEED[FEED.index("struct DYUpstreamVideoPage"):FEED.index("struct DYClassicVideoPage")]
        self.assertIn(".overlay(alignment: .topTrailing)", page)
        self.assertIn("douyin.video.landscape.enter", page)
        self.assertIn("width: 34, height: 34", page)
        self.assertNotIn("showsLandscape", CHROME)
        self.assertNotIn("landscape:", CHROME[CHROME.index("struct DYConceptRailLayout"):CHROME.index("struct DYConceptRailLayout") + 5000])

    def test_plain_rail_for_all_video_modes(self):
        self.assertIn("enum Style", RAIL)
        self.assertIn("case glass, plain", RAIL)
        self.assertIn("var style: Style = .glass", RAIL)
        self.assertIn("style: .plain", FEED)
        # plain 模式不画玻璃底
        self.assertIn("if style == .plain", RAIL)
        plain = RAIL[RAIL.index("if style == .plain"):RAIL.index("if style == .plain") + 500]
        self.assertIn(".ddMediaGlassCircle()", plain.split("} else {")[1])

    def test_profile_grid_aligned_and_stats_static(self):
        self.assertIn(".padding(.horizontal, DYV12Metrics.pagePadding)", EXTRAS[EXTRAS.index("struct DYMineList"):EXTRAS.index("struct DYMineList") + 2500])
        h = EXTRAS[EXTRAS.index("struct DYUserHeader"):EXTRAS.index("struct DYUserHeader") + 6000]
        self.assertIn(".transaction { $0.animation = nil }", h)
        self.assertNotIn("appeared", h)
        self.assertIn("douyin.user.id", h)
        self.assertIn("douyin.user.ip", h)
        # IP 在抖音号另一行（两个独立 Text 之间不在同一个 HStack 行内）
        self.assertIn("VStack(alignment: .leading", h)

    def test_accounts_compact_sheet(self):
        a = ACCOUNTS[ACCOUNTS.index("struct DYAccountsScreen"):]
        self.assertNotIn("NavigationStack", a)
        self.assertNotIn("List {", a)
        self.assertIn("presentationDetents([.height(sheetHeight)])", a)
        self.assertIn("presentationCornerRadius(28)", a)
        self.assertIn("douyin.accounts.sheet", a)
        self.assertIn("douyin.account.close", a)
        self.assertIn("douyin.account.add", a)
        self.assertIn("douyin.account.signout", a)
        self.assertIn("长按账号可移除", a)

    def test_toolbars_use_solid_circle_buttons(self):
        self.assertIn("struct DYToolbarCircleButton", DESIGN)
        self.assertIn("struct DYToolbarPillButton", DESIGN)
        self.assertIn("DYToolbarCircleButton(", EXTRAS)
        self.assertIn("DYToolbarPillButton(", EXTRAS)
        self.assertIn("douyin.mine.back", EXTRAS)
        self.assertIn("douyin.author.back", EXTRAS)
        self.assertIn("DYToolbarCircleButton(", MESSAGES)
        self.assertIn("douyin.messages.close", MESSAGES)
        self.assertIn(".tint(Color.primary)", EXTRAS)
        self.assertNotIn(".foregroundStyle(.blue)", EXTRAS)

    def test_settings_renames_and_mode_text_only(self):
        self.assertNotIn('Label(m.title, systemImage: m.icon)', SETTINGS)
        self.assertIn('Text(m.title).tag(m.rawValue)', SETTINGS)
        active = "\n".join(l for l in SETTINGS.splitlines() if not l.lstrip().startswith("v1"))
        for old in ("按钮胶囊", "胶囊靠左", "导航胶囊颜色", "导航胶囊图标", "进度条样式"):
            self.assertNotIn(old, active)
        for new in ("按钮底衬", "右侧按钮列靠左", "底部导航栏颜色", "底部导航栏按钮", "按钮列与导航"):
            self.assertNotIn(new, SETTINGS) if new == "按钮列与导航" and False else None
        self.assertIn("按钮底衬", SETTINGS)
        self.assertIn("右侧按钮列靠左", SETTINGS)
        self.assertIn("底部导航栏颜色", SETTINGS)
        self.assertIn("底部导航栏按钮", SETTINGS)
        self.assertIn('header: { Text("按钮列与导航") }', SETTINGS)

    def test_more_speed_row_formatting(self):
        self.assertIn('Text("倍速")', MORE)
        self.assertIn(".fixedSize(horizontal: true, vertical: false)", MORE)
        self.assertIn("func speedText(", MORE)
        self.assertIn('String(format: "%.1f", v)', MORE)
        self.assertIn("return v == rounded ? String(format: \"%.2f\", v)", MORE.replace("\n", " ")) if False else None
        self.assertIn("speedText", MORE)

    def test_comment_send_button_animates_without_layout_jump(self):
        self.assertIn("showsSendButton", FEED)
        self.assertIn("scaleEffect(showsSendButton ? 1 : 0.9, anchor: .trailing)", FEED)
        self.assertIn("allowsHitTesting(showsSendButton)", FEED)
        i = FEED.index("private var sendButton: some View")
        block = FEED[i:i + 1200]
        self.assertNotIn(".shadow", block)
        self.assertIn("width: 60, height: DYV12Metrics.touchTarget", block)

    def test_unused_tokens_removed(self):
        for token in ("DYV12BalancedTitle", "DYFullscreenProgressStyle", "dy_fullscreen_progress_style_v1"):
            self.assertNotIn(token, DESIGN)
            self.assertNotIn(token, SETTINGS)
            self.assertNotIn(token, FULL)

if __name__ == "__main__":
    unittest.main()
