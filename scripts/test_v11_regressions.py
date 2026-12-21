#!/usr/bin/env python3
"""v11 回归检查：横屏 / 文案自动展开 / 主页 / 评论区 / 滑动 / 菜单风格。

纯静态源码检查，不联网、不编译；逻辑层的属性测试见 DouDuoTests/DYCaptionPolicyTests.swift。
"""
import pathlib
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[1]
SRC = ROOT / "DouDuo"
FEED = (SRC / "DouyinFeedView.swift").read_text()
TITLE = (SRC / "DouyinExpandableTitle.swift").read_text()
POLICY = (SRC / "DYCaptionPolicy.swift").read_text()
LAND = (SRC / "DYLiveLandscape.swift").read_text()
APP = (SRC / "DouDuoApp.swift").read_text()
SETTINGS = (SRC / "DYSettingsScreen.swift").read_text()
EXTRAS = (SRC / "DouyinExtras.swift").read_text()
PAGER = (SRC / "DYFeedPager.swift").read_text()
GESTURE = (SRC / "PlayerGestureView.swift").read_text()
FULLSCREEN = (SRC / "DYFullscreenChrome.swift").read_text()
FORWARD = (SRC / "DouyinForwardPanel.swift").read_text()


class CaptionAutoExpand(unittest.TestCase):
    def test_settings_exposes_switch_mode_and_line_limit(self):
        for key in (
            "settings.captionAutoExpand",
            "settings.captionAutoExpand.mode",
            "settings.captionAutoExpand.maxLines",
        ):
            self.assertIn(key, SETTINGS)
        self.assertIn('header: { Text("视频文案") }', SETTINGS)
        self.assertIn("@AppStorage(DYCaptionAutoExpand.enabledKey) private var captionAutoExpand = true", SETTINGS)
        self.assertIn(".smart.rawValue", SETTINGS)
        self.assertIn("private var captionAutoExpandMaxLines = 0", SETTINGS)

    def test_policy_has_three_modes_and_smart_uses_both_bounds(self):
        for case in ("case smart, likeHeight, videoSafe", "case .smart: return min(like, safe)"):
            self.assertIn(case, POLICY)
        self.assertIn("guard enabled else { return 0 }", POLICY)
        self.assertIn("static let enabledKey = \"douyin_caption_auto_expand_v1\"", POLICY)
        self.assertIn("static let modeKey = \"douyin_caption_auto_expand_mode_v1\"", POLICY)
        self.assertIn("static let maxLinesKey = \"douyin_caption_auto_expand_max_lines_v1\"", POLICY)
        self.assertIn('LineLimitOption(value: 0, title: "不限行数")', POLICY)

    def test_fullscreen_video_has_zero_safe_height(self):
        # 视频铺满 / 找不到 fittedVideoBottom 时，视频下方可用留白必须为 0，智能模式因此不会自动展开挡画面。
        i = FEED.index("private var captionVideoSafeMaxHeight")
        block = FEED[i:i + 700]
        self.assertIn("guard let bottom = fittedVideoBottom else { return 0 }", block)
        j = FEED.index("private var fittedVideoBottom")
        fitted = FEED[j:j + 700]
        self.assertIn("DYVideoFit.contentSize(container: pageSize", fitted)

    def test_adaptive_caption_has_no_internal_scroll_clipping(self):
        i = TITLE.index("struct DYAdaptiveCaption")
        block = TITLE[i:]
        self.assertNotIn("ScrollView", block)
        self.assertNotIn("maxHeight", block)
        # 手动展开分支直接 Text(fullCaption) + fixedSize，原生完整高度。
        self.assertIn("if showsFull {", block)
        self.assertIn(".fixedSize(horizontal: false, vertical: true)", block)
        self.assertIn("Button(\"展开\")", block)

    def test_default_info_uses_adaptive_caption_and_measures_header(self):
        self.assertIn("DYAdaptiveCaption(text: item.desc", FEED)
        self.assertIn("likeTopMaxHeight: captionLikeTopMaxHeight", FEED)
        self.assertIn("videoSafeMaxHeight: captionVideoSafeMaxHeight", FEED)
        self.assertIn("private var infoHeaderHeight: CGFloat = 0", FEED)
        self.assertIn("infoHeaderHeight = $0", FEED)
        self.assertNotIn(".frame(maxHeight: infoMaxBlockHeight)", FEED)

    def test_policy_property_tests_are_registered(self):
        self.assertTrue((ROOT / "DouDuoTests" / "DYCaptionPolicyTests.swift").exists())
        project = (ROOT / "project.yml").read_text()
        self.assertIn("DouDuo/DYCaptionPolicy.swift", project)


class LandscapeMode(unittest.TestCase):
    def test_long_press_menu_lock_is_gone(self):
        self.assertNotIn("id: DYOrientationLock.moreIdentifier", FEED)
        self.assertNotIn("struct DYOrientationLockMenu", LAND)

    def test_video_landscape_enter_and_exit_controls_exist(self):
        self.assertIn("douyin.video.landscape.enter", FEED)
        self.assertIn("douyin.video.landscape.exit", FULLSCREEN)
        self.assertIn("退出全屏", FULLSCREEN)
        self.assertIn("横屏观看", FEED)
        self.assertIn("final class DYVideoLandscape", LAND)

    def test_app_delegate_priority(self):
        # 直播方向 > 视频页横屏 > 全局横屏
        live = APP.index("DYLiveOrientation.lock")
        video = APP.index("DYVideoLandscape.lock")
        globalLock = APP.index("DYOrientationLock.current.mask")
        self.assertLess(live, video)
        self.assertLess(video, globalLock)

    def test_global_landscape_moved_to_settings(self):
        self.assertIn("settings.globalLandscape", SETTINGS)
        self.assertIn('title: "全局横屏"', SETTINGS)
        self.assertIn('var shortTitle: String { "全局横屏" }', LAND)

    def test_rotation_is_deferred_and_respects_video_lock(self):
        i = LAND.index("static func set(")
        body = LAND[i:i + 700]
        self.assertIn("asyncAfter", body)
        self.assertIn("DYVideoLandscape.lock == nil", LAND)


class ProfileAndFollowMark(unittest.TestCase):
    def test_douyin_id_is_parsed_and_displayed(self):
        self.assertIn("var uniqueId: String? = nil", EXTRAS)
        self.assertIn("var shortId: String? = nil", EXTRAS)
        self.assertIn("var douyinId: String?", EXTRAS)
        self.assertIn("uniqueId: u.unique_id || ''", EXTRAS)
        self.assertIn("shortId: u.short_id ? String(u.short_id) : ''", EXTRAS)
        self.assertIn("douyin.user.id", EXTRAS)
        self.assertIn('Text(copiedID ? "已复制抖音号" : "抖音号：\\(douyinId)")', EXTRAS)
        self.assertIn("copyDouyinID", EXTRAS)
        self.assertIn("douyin.user.ip", EXTRAS)

    def test_author_bio_expands_fully(self):
        self.assertIn("var expandBio = false", EXTRAS)
        self.assertIn("DYUserHeader(user: u, expandBio: true)", EXTRAS)
        self.assertIn(".lineLimit(expandBio ? nil : 3)", EXTRAS)

    def test_mine_toolbar_duplicate_account_button_removed(self):
        self.assertNotIn("douyin.mine.accounts.toolbar", EXTRAS)
        self.assertIn("douyin.mine.accounts", EXTRAS)

    def test_followed_author_no_longer_shows_green_check(self):
        i = FEED.index("// v11：已关注的作者不再在头像下挂绿色对勾")
        block = FEED[i:i + 450]
        self.assertIn("if !followed {", block)
        self.assertIn("DYAuthorFollowMark(followed: false)", block)
        self.assertNotIn("DYAuthorFollowMark(followed: true", block)


class CommentAndGestures(unittest.TestCase):
    def test_comment_input_bar_order_and_send_button(self):
        i = FEED.index('TextField(replyTo == nil ? "分享你此刻的想法"')
        block = FEED[i:i + 3200]
        self.assertLess(block.index("douyin.comment.input"), block.index("douyin.comment.image"))
        self.assertLess(block.index("douyin.comment.image"), block.index("douyin.comment.emoji"))
        self.assertIn("sendButton", block)
        self.assertIn(".submitLabel(.send)", block)
        self.assertIn(".onSubmit", block)
        self.assertIn('Text("发送")', FEED)

    def test_boost_edge_zone_is_narrower_and_gestures_nonblocking(self):
        self.assertIn("static let boostEdgeFraction: CGFloat = 0.16", GESTURE)
        for line in (
            "pan.cancelsTouchesInView = false",
            "single.cancelsTouchesInView = false",
            "double.cancelsTouchesInView = false",
            "long.cancelsTouchesInView = false",
            "pan.delaysTouchesBegan = false",
            "pan.delaysTouchesEnded = false",
        ):
            self.assertIn(line, GESTURE)

    def test_scroll_state_no_longer_redraws_whole_page(self):
        # 分页器内部维护滚动状态；外层页面不再保留无用的 userScrolling 绑定。
        self.assertIn("@State private var userScrolling = false", PAGER)
        self.assertNotIn("userScrolling", EXTRAS)


class UnifiedMenuStyle(unittest.TestCase):
    def test_forward_panel_and_video_options_are_dark_glass(self):
        self.assertIn(".environment(\\.colorScheme, .dark)", FORWARD)
        self.assertIn("Color(red: 0.10, green: 0.10, blue: 0.115)", FORWARD)
        options = (SRC / "DYVideoOptionsPanel.swift").read_text()
        self.assertIn(".environment(\\.colorScheme, .dark)", options)
        self.assertIn("Color.white.opacity(0.09)", options)

    def test_settings_feedback_section_removed(self):
        self.assertNotIn('header: { Text("反馈与通知") }', SETTINGS)
        self.assertNotIn("问题反馈", SETTINGS)
        self.assertNotIn("我的反馈", SETTINGS)


if __name__ == "__main__":
    unittest.main()