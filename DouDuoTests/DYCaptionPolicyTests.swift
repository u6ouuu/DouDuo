import CoreGraphics
import Foundation
import Testing

/// 文案自动展开的纯逻辑属性测试：覆盖 v11 反馈里的「全屏视频被文案挡住」「手动展开高度被裁切」等回归。
@Suite("视频文案自动展开策略")
struct DYCaptionPolicyTests {
    private let lineHeight: CGFloat = 20

    @Test func defaultSettingsKeepSmartModeAndNoLineCap() {
        #expect(DYCaptionAutoExpand.enabledKey == "douyin_caption_auto_expand_v1")
        #expect(DYCaptionAutoExpand.modeKey == "douyin_caption_auto_expand_mode_v1")
        #expect(DYCaptionAutoExpand.maxLinesKey == "douyin_caption_auto_expand_max_lines_v1")
        #expect(DYCaptionAutoExpand.Mode.allCases == [.smart, .likeHeight, .videoSafe])
        #expect(DYCaptionAutoExpand.maxLineOptions.map(\.value) == [3, 4, 5, 0])
        #expect(DYCaptionAutoExpand.maxLineOptions.last?.title == "不限行数")

        let defaultBudget = DYCaptionAutoExpand.budget(
            enabled: true, mode: .smart, likeTopMaxHeight: 240, videoSafeMaxHeight: 180
        )
        #expect(defaultBudget == 180)
    }

    @Test func smartBudgetNeverExceedsEitherSafetyBoundary() {
        for enabled in [false, true] {
            for like in [CGFloat(0), 1, 80, 240] {
                for safe in [CGFloat(0), 1, 60, 400] {
                    for mode in DYCaptionAutoExpand.Mode.allCases {
                        let budget = DYCaptionAutoExpand.budget(
                            enabled: enabled, mode: mode, likeTopMaxHeight: like, videoSafeMaxHeight: safe
                        )
                        #expect(budget >= 0)
                        if !enabled {
                            #expect(budget == 0)
                        }
                        switch mode {
                        case .smart:
                            #expect(budget == min(max(0, like), max(0, safe)))
                            #expect(budget <= max(0, like))
                            #expect(budget <= max(0, safe))
                        case .likeHeight:
                            #expect(budget == max(0, like))
                        case .videoSafe:
                            #expect(budget == max(0, safe))
                        }
                    }
                }
            }
        }
    }

    @Test func fullScreenVideoNeverAutoExpandsInSmartMode() {
        // 铺满 / 全屏视频：视频底边到文案区没有留白（videoSafe = 0），即使点赞按钮很高也不自动展开。
        let budget = DYCaptionAutoExpand.budget(
            enabled: true, mode: .smart, likeTopMaxHeight: 320, videoSafeMaxHeight: 0
        )
        #expect(budget == 0)
        for height in [CGFloat(0), 30, 60, 120, 300] {
            #expect(!DYCaptionAutoExpand.autoExpanded(
                fullHeight: height, budget: budget, lineHeight: lineHeight, maxLines: 0
            ))
        }
    }

    @Test(arguments: [
        CGFloat(0), 1, 20, 39, 40, 41, 44, 45, 60, 100, 121, 122, 122.5, 123, 200, 500
    ])
    func autoExpandOnlyWhenWholeCaptionFitsBudgetAndLineLimit(_ height: CGFloat) {
        for like in [CGFloat(0), 80, 122, 300] {
            for safe in [CGFloat(0), 40, 122, 260] {
                for mode in DYCaptionAutoExpand.Mode.allCases {
                    for maxLines in [0, 3, 4, 5] {
                        let budget = DYCaptionAutoExpand.budget(
                            enabled: true, mode: mode, likeTopMaxHeight: like, videoSafeMaxHeight: safe
                        )
                        let within = DYCaptionAutoExpand.withinLineLimit(
                            fullHeight: height, lineHeight: lineHeight, maxLines: maxLines
                        )
                        let expected = budget > 1 && height > 0 && height <= budget + 0.5 && within
                        let actual = DYCaptionAutoExpand.autoExpanded(
                            fullHeight: height, budget: budget, lineHeight: lineHeight, maxLines: maxLines
                        )
                        #expect(actual == expected)
                        if actual {
                            #expect(height <= budget + 0.5)
                            #expect(within)
                        }
                        if budget <= 1 || height <= 0 {
                            #expect(!actual)
                        }
                    }
                }
            }
        }
    }

    @Test func lineLimitIsOnlyAppliedWhenConfigured() {
        #expect(DYCaptionAutoExpand.withinLineLimit(fullHeight: 10_000, lineHeight: lineHeight, maxLines: 0))
        #expect(DYCaptionAutoExpand.withinLineLimit(fullHeight: 66, lineHeight: lineHeight, maxLines: 3))
        #expect(!DYCaptionAutoExpand.withinLineLimit(fullHeight: 66.5, lineHeight: lineHeight, maxLines: 3))
        #expect(DYCaptionAutoExpand.withinLineLimit(fullHeight: 86, lineHeight: lineHeight, maxLines: 4))
        #expect(!DYCaptionAutoExpand.withinLineLimit(fullHeight: 86.5, lineHeight: lineHeight, maxLines: 4))
    }

    @Test func manualExpansionAlwaysShowsWholeCaptionWithoutClipping() {
        for height in [CGFloat(0), 20, 60, 400, 2000] {
            for budget in [CGFloat(0), 80, 400] {
                let auto = DYCaptionAutoExpand.autoExpanded(
                    fullHeight: height, budget: budget, lineHeight: lineHeight, maxLines: 4
                )
                let short = DYCaptionAutoExpand.isShortByLines(fullHeight: height, lineHeight: lineHeight)
                // 用户手动展开后，无论高度是否超过预算 / 行数上限都显示全文。
                #expect(DYCaptionAutoExpand.showsFull(
                    fullHeight: height, budget: budget, lineHeight: lineHeight, maxLines: 4, expanded: true
                ))
                #expect(!DYCaptionAutoExpand.showsFull(
                    fullHeight: height, budget: budget, lineHeight: lineHeight, maxLines: 4, expanded: false
                ) == !(auto || short))
            }
        }
    }

    @Test func shortCaptionShowsFullyWithoutExpandButton() {
        #expect(!DYCaptionAutoExpand.isShortByLines(fullHeight: 0, lineHeight: lineHeight))
        #expect(DYCaptionAutoExpand.isShortByLines(fullHeight: 44, lineHeight: lineHeight))
        #expect(!DYCaptionAutoExpand.isShortByLines(fullHeight: 44.5, lineHeight: lineHeight))
    }
}