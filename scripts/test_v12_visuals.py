#!/usr/bin/env python3
"""v12 视觉与交互静态回归：全屏控制层、评论发送按钮、消息文案、设置样式。"""
import pathlib
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[1]
SRC = ROOT / "DouDuo"
DESIGN = (SRC / "DYDesignV12.swift").read_text()
FULLSCREEN = (SRC / "DYFullscreenChrome.swift").read_text()
SETTINGS = (SRC / "DYSettingsScreen.swift").read_text()
FEED = (SRC / "DouyinFeedView.swift").read_text()
EXTRAS = (SRC / "DouyinExtras.swift").read_text()
PLAYER = (SRC / "ShortVideoPlayer.swift").read_text()
MESSAGES = (SRC / "DouyinMessages.swift").read_text()
CHROME = (SRC / "DYConceptChrome.swift").read_text()


class V12Visuals(unittest.TestCase):
    def test_design_tokens_are_concentric_and_monospaced(self):
        self.assertIn("static let cardRadius: CGFloat = 32", DESIGN)
        self.assertIn("static let cardPadding: CGFloat = 16", DESIGN)
        self.assertIn("static let innerRadius: CGFloat = cardRadius - cardPadding", DESIGN)
        self.assertIn("static let pagePadding: CGFloat = 20", DESIGN)
        self.assertIn("static let modulePadding: CGFloat = 16", DESIGN)
        self.assertIn("static let elementSpacing: CGFloat = 12", DESIGN)
        self.assertIn("static let outerSpacing: CGFloat = 16", DESIGN)
        self.assertIn("static let buttonSmall: CGFloat = 28", DESIGN)
        self.assertIn("static let buttonMedium: CGFloat = 34", DESIGN)
        self.assertIn("static let touchTarget: CGFloat = 44", DESIGN)
        self.assertIn("static let buttonLarge: CGFloat = 50", DESIGN)
        self.assertIn("static let inputLarge: CGFloat = 56", DESIGN)
        self.assertIn("static let inputMedium: CGFloat = 44", DESIGN)
        self.assertIn("static let inputSmall: CGFloat = 32", DESIGN)
        self.assertIn("static let tagLarge: CGFloat = 40", DESIGN)
        self.assertIn("static let iconLarge: CGFloat = 56", DESIGN)
        self.assertIn("static let listRowHeight: CGFloat = 52", DESIGN)
        self.assertIn("static let bottomBarHeight: CGFloat = 95", DESIGN)
        self.assertIn("static let homeIndicatorHeight: CGFloat = 34", DESIGN)
        self.assertNotIn("dyV12Stagger", DESIGN)
        self.assertNotIn("DYV12BalancedTitle", DESIGN)
        self.assertIn("dyV12Card", DESIGN)

    def test_fullscreen_overlay_has_controls_and_progress_styles(self):
        for token in (
            "douyin.video.landscape.exit",
            "douyin.video.fullscreen.more",
            "douyin.fullscreen.comments",
            "douyin.fullscreen.rate",
            "douyin.fullscreen.danmaku",
            "douyin.fullscreen.mute",
            "douyin.fullscreen.progress",
        ):
            self.assertIn(token, FULLSCREEN)
        self.assertNotIn("case line", DESIGN)
        self.assertNotIn("case segmented", DESIGN)
        self.assertNotIn("DYFullscreenProgressStyle", DESIGN)
        self.assertIn("monospacedDigit", FULLSCREEN)
        self.assertIn("TimelineView(.periodic", FULLSCREEN)
        self.assertIn("DragGesture(minimumDistance: 0", FULLSCREEN)
        self.assertIn("onScrubEnded", FULLSCREEN)
        self.assertIn("DYFullscreenMoreLayer", FULLSCREEN)
        self.assertIn("douyin.more.close", (SRC / "DYMoreBubble.swift").read_text())

    def test_fullscreen_single_tap_routes_through_player(self):
        self.assertIn("fullscreenLandscape: Bool = false", PLAYER)
        self.assertIn("onLandscapeSingleTap", PLAYER)
        self.assertIn("if fullscreenLandscape, let onLandscapeSingleTap", PLAYER)
        self.assertIn("fullscreenLandscape: videoLandscape.active", FEED)
        self.assertIn("onLandscapeSingleTap: landscapeSingleTapHandler", FEED)
        self.assertIn("fullscreenTapHide", FEED)

    def test_fullscreen_settings_exist(self):
        for key in (
            "settings.fullscreen.tapHide",
            "settings.fullscreen.autoHide",
        ):
            self.assertIn(key, SETTINGS)
        self.assertNotIn("settings.fullscreen.progressStyle", SETTINGS)
        self.assertIn("dy_fullscreen_tap_hide_v1", DESIGN)
        self.assertNotIn("dy_fullscreen_progress_style_v1", DESIGN)
        self.assertNotIn("dy_fullscreen_progress_style_v1", SETTINGS)
        self.assertNotIn("DYSettingsV12Style", DESIGN)
        self.assertNotIn("DYSettingsV12Style", SETTINGS)
        self.assertNotIn("dy_settings_style_v1", DESIGN)
        self.assertNotIn('title: "设置样式"', SETTINGS)
        self.assertIn("DDSettingTint.toggle", SETTINGS)

    def test_comment_send_button_is_fixed_height(self):
        i = FEED.index("private var sendButton: some View")
        block = FEED[i:i + 1200]
        self.assertIn(".frame(width: 60, height: DYV12Metrics.touchTarget)", block)
        self.assertIn(".fixedSize(horizontal: true, vertical: true)", block)
        self.assertNotIn(".frame(minWidth: 54, minHeight: 36)", block)

    def test_information_label_renamed_everywhere(self):
        for src in (FEED, MESSAGES, CHROME):
            self.assertNotIn('"信息"', src)
        self.assertIn('"messages": "消息"', FEED)
        self.assertIn('title: "消息"', MESSAGES)

    def test_profile_uses_shared_v12_card_and_monospaced_stats(self):
        i = EXTRAS.index("struct DYUserHeader: View")
        j = EXTRAS.index("\n}\n", EXTRAS.index("private func statTap", i)) + 3
        block = EXTRAS[i:j]
        self.assertIn(".dyV12Card()", block)
        self.assertIn(".monospacedDigit()", block)
        self.assertNotIn(".dyV12Stagger(", block)
        self.assertNotIn("appeared", block)
        self.assertIn("douyin.user.id", block)
        self.assertIn("douyin.user.ip", block)
        self.assertIn("copyDouyinID", block)
        self.assertIn("douyin.header.followers", block)
        # 我的页签不再用胶囊分段，改为不可换行的横向下划线
        self.assertIn("ScrollView(.horizontal, showsIndicators: false)", EXTRAS)
        self.assertNotIn(".fixedSize(horizontal: false, vertical: true)", EXTRAS[EXTRAS.index("private var content: some View"):EXTRAS.index("private var header: some View")])

    def test_fullscreen_button_is_compact_top_right_overlay(self):
        i = FEED.index("private func railSlots(_ fg: Color)")
        j = FEED.index("private func rateTitle", i)
        self.assertNotIn("douyin.video.landscape.enter", FEED[i:j])
        i2 = FEED.index("private func conceptColumn(_ fg: Color)")
        j2 = FEED.index("private func railSlots(_ fg: Color)", i2)
        self.assertNotIn("douyin.video.landscape.enter", FEED[i2:j2])
        page = FEED[FEED.index("struct DYUpstreamVideoPage"):FEED.index("struct DYClassicVideoPage")]
        self.assertIn(".overlay(alignment: .topTrailing)", page)
        self.assertIn("rectangle.landscape.rotate", page)
        self.assertIn("douyin.video.landscape.enter", page)
        self.assertIn("width: 34, height: 34", page)
        self.assertIn("width: 44, height: 44", page)


if __name__ == "__main__":
    unittest.main()
