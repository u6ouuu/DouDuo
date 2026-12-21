import SwiftUI
import UIKit

// MARK: - 全局触感与按压反馈（图标可以小，热区至少 44pt）

enum DYHaptics {
    static func light() {
        let g = UIImpactFeedbackGenerator(style: .light)
        g.prepare()
        g.impactOccurred()
    }
    static func selection() {
        let g = UISelectionFeedbackGenerator()
        g.prepare()
        g.selectionChanged()
    }
}

/// 统一按钮按压反馈：轻微缩放 + 降低透明度 + 一次轻触感，避免点了没反应的感觉。
struct DYPressButtonStyle: ButtonStyle {
    var scale: CGFloat = 0.94
    func makeBody(configuration: Configuration) -> some View {
        DYPressButtonBody(configuration: configuration, scale: scale)
    }
}

private struct DYPressButtonBody: View {
    let configuration: ButtonStyleConfiguration
    let scale: CGFloat
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? scale : 1)
            .opacity(configuration.isPressed ? 0.76 : 1)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.12), value: configuration.isPressed)
            .onChange(of: configuration.isPressed) { _, pressed in
                if pressed { DYHaptics.light() }
            }
    }
}

// MARK: - v12 设计系统：干净、克制、Apple SwiftUI 自适应布局

enum DYV12Metrics {
    // 参考 iOS 26 / iOS 18 官方组件尺寸与 402×874 最新画布；实际布局仍按 size class / 安全区自适应。

    // 间距采用 4pt 网格，整套页面控制在 8 个以内常用档位：4 / 8 / 12 / 16 / 20 / 24 / 28 / 32
    static let pagePadding: CGFloat = 20          // 页边距（官方建议 16，视觉稿参考 20）
    static let modulePadding: CGFloat = 16        // 模块内边距（12–20）
    static let elementSpacing: CGFloat = 12       // 元素间距
    static let outerSpacing: CGFloat = 16         // 模块外间距

    /// 嵌套同心圆角：外层 = 内层 + 内边距
    static let cardRadius: CGFloat = 32
    static let cardPadding: CGFloat = 16
    static let innerRadius: CGFloat = cardRadius - cardPadding  // 16
    static let tileRadius: CGFloat = 20
    static let tileInnerRadius: CGFloat = 16
    static let tilePadding: CGFloat = 4

    // 按钮：iOS 26 官方小 28 / 中 34 / 大 50；44 为触控大按钮分水岭；高度用 4 的倍数
    static let buttonSmall: CGFloat = 28
    static let buttonMedium: CGFloat = 34
    static let touchTarget: CGFloat = 44
    static let buttonLarge: CGFloat = 50

    // 输入框：大 56 / 中 44 / 小 32
    static let inputLarge: CGFloat = 56
    static let inputMedium: CGFloat = 44
    static let inputSmall: CGFloat = 32

    // 标签：大 40 / 中 28 / 小 16
    static let tagLarge: CGFloat = 40
    static let tagMedium: CGFloat = 28
    static let tagSmall: CGFloat = 16

    // 图标：大图标 56（快捷入口 40–80）/ 常规 28（24–36）/ 小 16（<24）
    static let iconLarge: CGFloat = 56
    static let iconRegular: CGFloat = 28
    static let iconSmall: CGFloat = 16

    // 栏高与画布参考：iOS 26 状态栏 62 / 标题栏 54 / 列表行 52 / 底部导航 95（交互 62 + 底距 21 + 指示器 34）
    static let canvasWidth: CGFloat = 402
    static let canvasHeight: CGFloat = 874
    static let statusBarHeight: CGFloat = 62
    static let navigationBarHeight: CGFloat = 54
    static let listRowHeight: CGFloat = 52
    static let listRowCompactHeight: CGFloat = 44     // iOS 18 列表行 / 标题栏兼容值
    static let customBarMedium: CGFloat = 48
    static let customBarLarge: CGFloat = 60
    static let bottomBarHeight: CGFloat = 95
    static let bottomBarInteractiveHeight: CGFloat = 62
    static let homeIndicatorHeight: CGFloat = 34
}

enum DYV12Palette {
    static let accent = Color(red: 1.0, green: 0.20, blue: 0.33)
    static let accentWarm = Color(red: 1.0, green: 0.38, blue: 0.46)
}

/// 多层柔和阴影代替边框：第一层贴边收紧，第二层向外扩散。
struct DYV12SoftCard: ViewModifier {
    var radius: CGFloat = DYV12Metrics.cardRadius
    var fill: AnyShapeStyle = AnyShapeStyle(Material.ultraThinMaterial)
    @Environment(\.colorScheme) private var scheme
    func body(content: Content) -> some View {
        content
            .background {
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(fill)
                    .overlay {
                        RoundedRectangle(cornerRadius: radius, style: .continuous)
                            .fill(Color.primary.opacity(scheme == .dark ? 0.035 : 0.025))
                    }
                    .shadow(color: .black.opacity(scheme == .dark ? 0.32 : 0.12), radius: 18, x: 0, y: 10)
                    .shadow(color: .black.opacity(scheme == .dark ? 0.16 : 0.06), radius: 4, x: 0, y: 2)
            }
    }
}

extension View {
    func dyV12Card(radius: CGFloat = DYV12Metrics.cardRadius,
                   fill: AnyShapeStyle = AnyShapeStyle(Material.ultraThinMaterial)) -> some View {
        modifier(DYV12SoftCard(radius: radius, fill: fill))
    }
}

// MARK: - 全屏沉浸模式设置

enum DYFullscreenChrome {
    static let tapHideKey = "dy_fullscreen_tap_hide_v1"
    static let autoHideKey = "dy_fullscreen_auto_hide_v1"
    static let defaultTapHide = true
    static let defaultAutoHide = true
}

// MARK: - 统一纯色工具栏按钮（替代系统蓝色 toolbar 图标）

/// 34pt 纯色圆形按钮 + 44pt 点击热区：返回 / 更多 / 添加账号等工具栏图标统一用它，避免系统默认蓝色。
struct DYToolbarCircleButton: View {
    let systemImage: String
    let label: String
    var prominent = false
    let identifier: String
    let action: () -> Void
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(prominent ? Color.white : Color.primary)
                .frame(width: 34, height: 34)
                .background(Circle().fill(prominent ? DYV12Palette.accent
                                                      : Color.primary.opacity(scheme == .dark ? 0.14 : 0.08)))
                .overlay(Circle().strokeBorder(Color.primary.opacity(scheme == .dark ? 0.10 : 0.06), lineWidth: 0.5))
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(DYPressButtonStyle())
        .accessibilityLabel(label)
        .accessibilityIdentifier(identifier)
    }
}

/// 纯色胶囊按钮：关注 / 已关注这类带文字的工具栏操作，强调色实心或中性底，不用系统蓝。
struct DYToolbarPillButton: View {
    let title: String
    let systemImage: String
    var prominent = true
    let identifier: String
    let action: () -> Void
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Image(systemName: systemImage)
                    .font(.system(size: 12, weight: .semibold))
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
                    .lineLimit(1)
            }
            .foregroundStyle(prominent ? Color.white : Color.primary)
            .padding(.horizontal, 12)
            .frame(height: 34)
            .background(Capsule().fill(prominent ? DYV12Palette.accent
                                                  : Color.primary.opacity(scheme == .dark ? 0.14 : 0.08)))
            .frame(height: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(DYPressButtonStyle())
        .accessibilityLabel(title)
        .accessibilityIdentifier(identifier)
    }
}
