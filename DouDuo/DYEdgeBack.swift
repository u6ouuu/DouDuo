import SwiftUI

/// 左缘右滑返回上一层：最左侧窄透明感应带 + 跟随手指的轻量箭头反馈。
/// 只用 simultaneousGesture，不抢内容本身的纵向滚动 / 点击；不依赖系统导航栈
/// （本工程大量页面是 fullScreenCover / 自定义返回）。达到阈值给一次轻触感。
struct DYEdgeBackStrip: ViewModifier {
    var enabled = true
    let action: () -> Void
    @State private var dragX: CGFloat = 0
    @State private var armed = false

    /// 感应带宽度：比系统左缘稍宽一点，优先让返回更容易点到。
    static let stripWidth: CGFloat = 24
    static let trigger: CGFloat = 58
    /// 松手/甩手判定：右滑超过 58pt，或预测落点超过 130pt（快速一甩），且横向明显大于纵向。
    static func shouldGoBack(translation: CGSize, predicted: CGSize) -> Bool {
        let horizontal = abs(translation.width) > abs(translation.height) * 1.15
        return horizontal && (translation.width > trigger || predicted.width > 130)
    }

    func body(content: Content) -> some View {
        content.overlay(alignment: .leading) {
            if enabled {
                ZStack(alignment: .leading) {
                    Color.clear
                        .frame(width: Self.stripWidth)
                        .contentShape(Rectangle())
                    if dragX > 3 {
                        HStack(spacing: 2) {
                            Image(systemName: "chevron.right")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(.white.opacity(0.9))
                        }
                        .frame(width: 30, height: 56)
                        .background(Capsule().fill(.black.opacity(0.26)))
                        .overlay(Capsule().strokeBorder(.white.opacity(0.16), lineWidth: 0.5))
                        .shadow(color: .black.opacity(0.18), radius: 6, y: 2)
                        .scaleEffect(min(1, 0.72 + dragX / 180), anchor: .leading)
                        .opacity(min(1, dragX / 28))
                        .offset(x: min(dragX * 0.36, 22))
                        .allowsHitTesting(false)
                    }
                }
                .frame(maxHeight: .infinity)
                // 顶部 130pt 让给导航栏 / 视频左上返回键：透明感应带会吃掉点按，不能盖在按钮上
                .padding(.top, 130)
                .simultaneousGesture(
                    DragGesture(minimumDistance: 6, coordinateSpace: .global)
                        .onChanged { v in
                            let dx = v.translation.width
                            let horizontal = dx > 0 && abs(dx) > abs(v.translation.height) * 1.05
                            let value = horizontal ? dx : 0
                            if abs(value - dragX) > 0.5 { dragX = value }
                            let nowArmed = value > Self.trigger - 8
                            if nowArmed && !armed {
                                armed = true
                                DYHaptics.light()
                            } else if !nowArmed && armed {
                                armed = false
                            }
                        }
                        .onEnded { v in
                            let go = Self.shouldGoBack(translation: v.translation, predicted: v.predictedEndTranslation)
                            armed = false
                            withAnimation(.easeOut(duration: 0.16)) { dragX = 0 }
                            if go { action() }
                        }
                )
                .accessibilityHidden(true)
                .accessibilityIdentifier("douyin.edge.back")
            }
        }
    }
}

extension View {
    /// 左缘右滑返回上一层（`enabled = false` 时不挂感应带，不占左缘）。
    func dyEdgeBack(enabled: Bool = true, _ action: @escaping () -> Void) -> some View {
        modifier(DYEdgeBackStrip(enabled: enabled, action: action))
    }
}
