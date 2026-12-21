import CoreGraphics
import Foundation

/// v11：推荐页文案自动展开设置与纯判定逻辑。
/// - 开关：是否自动把 2 行以上的短文案完整展开
/// - 规则：智能避让（同时不超过点赞位置 & 不挡视频）/ 按点赞位置 / 仅视频下方留白
/// - 最长行数：避免超长文案一进来就占掉半个屏幕
///
/// 把判定抽成纯函数，方便单元测试覆盖「全屏视频不自动展开」等不变量。
enum DYCaptionAutoExpand {
    static let enabledKey = "douyin_caption_auto_expand_v1"
    static let modeKey = "douyin_caption_auto_expand_mode_v1"
    static let maxLinesKey = "douyin_caption_auto_expand_max_lines_v1"

    enum Mode: String, CaseIterable, Identifiable, Equatable {
        case smart, likeHeight, videoSafe
        var id: String { rawValue }
        var title: String {
            switch self {
            case .smart: "智能避让（推荐）"
            case .likeHeight: "按点赞位置"
            case .videoSafe: "仅视频下方留白"
            }
        }
        var detail: String {
            switch self {
            case .smart: "同时满足：不高于右侧点赞按钮顶部，且完整落在视频画面下方，不遮挡视频"
            case .likeHeight: "以右侧点赞按钮顶部为上限；全屏视频上可能覆盖一部分画面"
            case .videoSafe: "只在视频画面下方的空白足够时展开，不看点赞位置"
            }
        }
    }

    struct LineLimitOption: Identifiable, Equatable {
        let value: Int
        let title: String
        var id: Int { value }
    }

    static let maxLineOptions: [LineLimitOption] = [
        LineLimitOption(value: 3, title: "最多 3 行"),
        LineLimitOption(value: 4, title: "最多 4 行"),
        LineLimitOption(value: 5, title: "最多 5 行"),
        LineLimitOption(value: 0, title: "不限行数"),
    ]

    /// 当前设置下自动展开的高度上限（0 = 不自动展开）
    static func budget(enabled: Bool, mode: Mode, likeTopMaxHeight: CGFloat, videoSafeMaxHeight: CGFloat) -> CGFloat {
        guard enabled else { return 0 }
        let like = max(0, likeTopMaxHeight)
        let safe = max(0, videoSafeMaxHeight)
        switch mode {
        case .smart: return min(like, safe)
        case .likeHeight: return like
        case .videoSafe: return safe
        }
    }

    static func withinLineLimit(fullHeight: CGFloat, lineHeight: CGFloat, maxLines: Int) -> Bool {
        guard maxLines > 0 else { return true }
        return fullHeight <= CGFloat(maxLines) * lineHeight + 6
    }

    /// 不挡视频、不越点赞位置、且不超过设置行数上限：直接全文显示（不用点展开）
    static func autoExpanded(fullHeight: CGFloat, budget: CGFloat, lineHeight: CGFloat, maxLines: Int) -> Bool {
        budget > 1 && fullHeight > 0 && fullHeight <= budget + 0.5
            && withinLineLimit(fullHeight: fullHeight, lineHeight: lineHeight, maxLines: maxLines)
    }

    /// 全文本身就不超过两行：按原生折叠即完整显示，不额外出现「展开」
    static func isShortByLines(fullHeight: CGFloat, lineHeight: CGFloat) -> Bool {
        fullHeight > 0 && fullHeight <= lineHeight * 2 + 4
    }

    static func showsFull(fullHeight: CGFloat, budget: CGFloat, lineHeight: CGFloat, maxLines: Int, expanded: Bool) -> Bool {
        expanded
            || autoExpanded(fullHeight: fullHeight, budget: budget, lineHeight: lineHeight, maxLines: maxLines)
            || isShortByLines(fullHeight: fullHeight, lineHeight: lineHeight)
    }
}