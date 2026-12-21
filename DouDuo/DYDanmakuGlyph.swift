import SwiftUI

/// 弹幕图标：圆角屏幕里两条不同长度的滚动条，和评论气泡明确区分。
/// 全屏、菜单、输入栏、设置统一用它，避免再拿 `text.bubble` 当弹幕。
struct DYDanmakuGlyph: View {
    var size: CGFloat = 18
    var color: Color = .primary

    var body: some View {
        let line = max(1.3, size * 0.085)
        let corner = size * 0.2
        VStack(spacing: size * 0.13) {
            HStack(spacing: size * 0.09) {
                Capsule().fill(color).frame(width: size * 0.3, height: size * 0.09)
                Capsule().fill(color.opacity(0.78)).frame(width: size * 0.2, height: size * 0.09)
            }
            HStack(spacing: size * 0.09) {
                Capsule().fill(color.opacity(0.55)).frame(width: size * 0.16, height: size * 0.09)
                Capsule().fill(color).frame(width: size * 0.36, height: size * 0.09)
            }
        }
        .frame(width: size, height: size)
        .overlay {
            RoundedRectangle(cornerRadius: corner, style: .continuous)
                .strokeBorder(color, lineWidth: line)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// 菜单/设置里用图标名描述弹幕时，统一映射成自定义弹幕图形。
enum DYDanmakuIconName {
    static let open = "text.bubble"
    static let fill = "text.bubble.fill"
    static func matches(_ name: String) -> Bool {
        name == open || name == fill
    }
}