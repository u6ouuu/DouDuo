// iOS 17 兼容层。
// 工程原本最低 iOS 26.0，代码里直接用了 iOS 18 / 26 / 27 才有的 SwiftUI 接口；
// 这里把它们收敛成 dy*/dd* 帮助方法：#available 分支继续走系统新 API，
// iOS 17 上走等价降级实现（毛玻璃代替液态玻璃、旧版 toolbar 修饰符等）。
// 编译请使用 Xcode 26 / 27（带 iOS 27 SDK），部署目标 17.0。

import Foundation
import SwiftUI
import UIKit

// MARK: - 液态玻璃（iOS 26 glassEffect → iOS 17 用 ultraThinMaterial 近似）

enum DDGlassKind { case regular, clear, identity }

/// 对应 SwiftUI iOS 26 的 `Glass`：只保留工程里实际用到的 regular / clear / identity、
/// tint(_:) 与 interactive(_:)，低版本同样能用同一套写法。
struct DDGlass {
    var kind: DDGlassKind = .regular
    var tintColor: Color? = nil
    var interactiveEnabled: Bool = false

    static let regular = DDGlass(kind: .regular)
    static let clear = DDGlass(kind: .clear)
    static let identity = DDGlass(kind: .identity)

    func tint(_ color: Color) -> DDGlass {
        var copy = self
        copy.tintColor = color
        return copy
    }

    func interactive(_ enabled: Bool = true) -> DDGlass {
        var copy = self
        copy.interactiveEnabled = enabled
        return copy
    }

    @available(iOS 26.0, *)
    var systemGlass: Glass {
        var glass: Glass
        switch kind {
        case .identity: glass = .identity
        case .clear: glass = .clear
        case .regular: glass = .regular
        }
        if kind != .identity {
            if let tintColor { glass = glass.tint(tintColor) }
            if interactiveEnabled { glass = glass.interactive() }
        }
        return glass
    }
}

extension View {
    /// `.glassEffect(_:in:)` 的 iOS 17 兼容版：
    /// iOS 26+ 走系统液态玻璃；低版本用 `.ultraThinMaterial` 垫底，有 tint 时再叠一层着色。
    /// `.identity` 表示不加任何底（调用方自己画背景）。
    @ViewBuilder
    func ddGlassEffect<S: Shape>(_ glass: DDGlass = .regular, in shape: S) -> some View {
        if #available(iOS 26.0, *) {
            self.glassEffect(glass.systemGlass, in: shape)
        } else if glass.kind == .identity {
            self
        } else {
            self.background {
                ZStack {
                    shape.fill(.ultraThinMaterial)
                    if let tint = glass.tintColor { shape.fill(tint) }
                }
            }
        }
    }

    /// `.scrollEdgeEffectHidden(_:for:)` 的 iOS 17 兼容版。
    /// 滚动边缘效果是 iOS 26 才有的，低版本没有可隐藏的东西，直接原样返回。
    @ViewBuilder
    func dyScrollEdgeEffectHidden(_ hidden: Bool = true, for edges: Edge.Set = .all) -> some View {
        if #available(iOS 26.0, *) {
            self.scrollEdgeEffectHidden(hidden, for: edges)
        } else {
            self
        }
    }

    /// `.toolbarVisibility(_:for:)`（iOS 18+）→ iOS 17 用旧名 `.toolbar(_:for:)`。
    @ViewBuilder
    func dyToolbarVisibility(_ visibility: Visibility, for bar: ToolbarPlacement) -> some View {
        if #available(iOS 18.0, *) {
            self.toolbarVisibility(visibility, for: bar)
        } else {
            self.toolbar(visibility, for: bar)
        }
    }

    /// `.toolbarBackgroundVisibility(_:for:)`（iOS 18+）→ iOS 17 用 `.toolbarBackground(_:for:)`。
    @ViewBuilder
    func dyToolbarBackgroundVisibility(_ visibility: Visibility, for bar: ToolbarPlacement) -> some View {
        if #available(iOS 18.0, *) {
            self.toolbarBackgroundVisibility(visibility, for: bar)
        } else {
            self.toolbarBackground(visibility, for: bar)
        }
    }

    @ViewBuilder
    func dyToolbarBackgroundVisibility(_ visibility: Visibility, for bar: ToolbarPlacement, _ bar2: ToolbarPlacement) -> some View {
        if #available(iOS 18.0, *) {
            self.toolbarBackgroundVisibility(visibility, for: bar, bar2)
        } else {
            self.toolbarBackground(visibility, for: bar, bar2)
        }
    }

    /// `.toolbarMinimizationBehavior(.never, for:)`（iOS 27+）：
    /// 低版本导航栏本来就不会随滚动自动最小化，等价于 .never，直接原样返回。
    @ViewBuilder
    func dyToolbarMinimizationNever(for bar: ToolbarPlacement) -> some View {
        if #available(iOS 27.0, *) {
            self.toolbarMinimizationBehavior(.never, for: bar)
        } else {
            self
        }
    }

    /// `.onScrollPhaseChange`（iOS 18+）：低版本退化为空操作，需要「用户有没有滑动」的地方由调用方用拖拽手势兜底。
    /// 参数用自定义的 `DYScrollPhase` 而不是 iOS 18 才有的 `ScrollPhase`，避免在 deployment target 17.0 下引用新类型。
    @ViewBuilder
    func dyOnScrollPhaseChange(_ action: @escaping (DYScrollPhase, DYScrollPhase) -> Void) -> some View {
        if #available(iOS 18.0, *) {
            self.onScrollPhaseChange { oldPhase, newPhase in
                action(DYScrollPhase(oldPhase), DYScrollPhase(newPhase))
            }
        } else {
            self
        }
    }
}

/// 对应 SwiftUI iOS 18 的 `ScrollPhase`，只保留工程里用到的 `.idle` / `.interacting`。
enum DYScrollPhase {
    case idle, interacting, other

    @available(iOS 18.0, *)
    init(_ phase: ScrollPhase) {
        if phase == .idle { self = .idle }
        else if phase == .interacting { self = .interacting }
        else { self = .other }
    }
}

/// `.defaultScrollAnchor(_:for:)`（带 role 的重载要求 iOS 18+）：iOS 17 上 `.defaultScrollAnchor(_:)` 已经把初始位置和内容变化都贴到锚点，低版本 no-op。
enum DYScrollAnchorRole { case initialOffset, sizeChanges }

extension View {
    @ViewBuilder
    func dyDefaultScrollAnchor(_ anchor: UnitPoint, for role: DYScrollAnchorRole) -> some View {
        if #available(iOS 18.0, *) {
            switch role {
            case .initialOffset: self.defaultScrollAnchor(anchor, for: .initialOffset)
            case .sizeChanges: self.defaultScrollAnchor(anchor, for: .sizeChanges)
            }
        } else {
            self
        }
    }
}

// MARK: - Mutex（Synchronization.Mutex 要求 iOS 18+，低版本用 NSLock 实现同样的 withLock 用法）

final class DDMutex<Value>: @unchecked Sendable {
    private let lock = NSLock()
    private var value: Value

    init(_ value: Value) { self.value = value }

    @discardableResult
    func withLock<Result>(_ body: (inout Value) throws -> Result) rethrows -> Result {
        lock.lock()
        defer { lock.unlock() }
        return try body(&value)
    }
}
// MARK: - 按钮样式（iOS 26 的 .glassProminent → iOS 17 用 .borderedProminent 近似）

struct DYGlassProminentButtonStyle: ViewModifier {
    @ViewBuilder func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content.buttonStyle(.glassProminent)
        } else {
            content.buttonStyle(.borderedProminent)
        }
    }
}

// MARK: - 滚动交互兜底（iOS 18 onScrollPhaseChange 的替代）

extension View {
    /// iOS 17 兜底：手指在内容上拖动即视为「用户滚动过」。
    /// iOS 18+ 什么都不做（交给 onScrollPhaseChange 精确判断 .interacting）。
    @ViewBuilder
    func dyUserScrollFallback(_ onInteract: @escaping () -> Void) -> some View {
        if #available(iOS 18.0, *) {
            self
        } else {
            self.simultaneousGesture(
                DragGesture(minimumDistance: 5)
                    .onChanged { _ in onInteract() }
            )
        }
    }
}


// MARK: - Color.mix(with:by:)（iOS 18+ → iOS 17 用 UIColor 分量插值近似）

extension Color {
    /// `Color.mix(with:by:)` 的 iOS 17 兼容版。
    func ddMix(with other: Color, by fraction: Double) -> Color {
        if #available(iOS 18.0, *) {
            return self.mix(with: other, by: fraction)
        }
        let t = CGFloat(min(max(fraction, 0), 1))
        let a = UIColor(self), b = UIColor(other)
        var r1: CGFloat = 0, g1: CGFloat = 0, b1: CGFloat = 0, a1: CGFloat = 1
        var r2: CGFloat = 0, g2: CGFloat = 0, b2: CGFloat = 0, a2: CGFloat = 1
        guard a.getRed(&r1, green: &g1, blue: &b1, alpha: &a1),
              b.getRed(&r2, green: &g2, blue: &b2, alpha: &a2) else { return self }
        return Color(red: Double(r1 + (r2 - r1) * t),
                     green: Double(g1 + (g2 - g1) * t),
                     blue: Double(b1 + (b2 - b1) * t),
                     opacity: Double(a1 + (a2 - a1) * t))
    }
}
