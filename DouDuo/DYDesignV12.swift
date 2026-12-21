import SwiftUI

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
    static let success = Color(red: 0.22, green: 0.86, blue: 0.55)
    static let surface = Color(red: 0.12, green: 0.12, blue: 0.14)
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

    /// 元素错开依次淡入：索引越大延迟越多，在 onAppear 时只播一次。
    func dyV12Stagger(_ index: Int, appeared: Bool, step: Double = 0.055) -> some View {
        self
            .opacity(appeared ? 1 : 0)
            .offset(y: appeared ? 0 : 14)
            .animation(.spring(response: 0.46, dampingFraction: 0.86).delay(Double(max(0, index)) * step),
                       value: appeared)
    }

}

/// 标题均衡换行：限制两行、居中并略微收紧字号，避免最后一行只剩一个孤字。
struct DYV12BalancedTitle: View {
    let text: String
    var font: Font = .headline
    var alignment: TextAlignment = .center
    var body: some View {
        Text(text)
            .font(font)
            .multilineTextAlignment(alignment)
            .lineLimit(2)
            .minimumScaleFactor(0.9)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: alignment == .center ? .center : .leading)
    }
}

// MARK: - v12 全屏沉浸模式设置

enum DYFullscreenChrome {
    static let tapHideKey = "dy_fullscreen_tap_hide_v1"
    static let autoHideKey = "dy_fullscreen_auto_hide_v1"
    static let progressStyleKey = "dy_fullscreen_progress_style_v1"
    static let defaultTapHide = true
    static let defaultAutoHide = true
}

enum DYFullscreenProgressStyle: String, CaseIterable, Identifiable {
    case capsule
    case line
    case segmented
    var id: String { rawValue }
    var title: String {
        switch self {
        case .capsule: return "胶囊"
        case .line: return "细线"
        case .segmented: return "分段"
        }
    }
    var detail: String {
        switch self {
        case .capsule: return "圆润胶囊轨道，拖动感更强"
        case .line: return "极细线段，画面最干净"
        case .segmented: return "分段刻度，进度节奏一目了然"
        }
    }
}

// MARK: - v12 设置页样式

enum DYSettingsV12Style: String, CaseIterable, Identifiable {
    case glass
    case minimal
    case dashboard
    var id: String { rawValue }
    var title: String {
        switch self {
        case .glass: return "玻璃卡片"
        case .minimal: return "极简清单"
        case .dashboard: return "仪表盘"
        }
    }
    var subtitle: String {
        switch self {
        case .glass: return "通透毛玻璃分组，层次柔和"
        case .minimal: return "紧凑纯列表，信息密度更高"
        case .dashboard: return "更紧凑的卡片分区，重点更突出"
        }
    }
    var icon: String {
        switch self {
        case .glass: return "rectangle.3.group.fill"
        case .minimal: return "list.bullet"
        case .dashboard: return "square.grid.2x2.fill"
        }
    }
    static let key = "dy_settings_style_v1"
}
