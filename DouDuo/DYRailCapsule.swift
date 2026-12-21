import SwiftUI

struct DYRailSlot {
    enum Glyph { case symbol(String), fit(inward: Bool) }
    let id: String
    let glyph: Glyph
    var text: String = ""
    let tint: Color
    var label: String? = nil
    var reservesText = false
    var iconScale: CGFloat = 1
    /// 要把自己在屏幕上的位置报出去的格子（转发：对话框尖角指着它）
    var onFrame: ((CGRect) -> Void)? = nil
    let action: () -> Void

    init(id: String, icon: String, text: String = "", tint: Color, label: String? = nil, reservesText: Bool = false,
         iconScale: CGFloat = 1, onFrame: ((CGRect) -> Void)? = nil, action: @escaping () -> Void) {
        self.id = id; glyph = .symbol(icon); self.text = text; self.tint = tint; self.label = label
        self.reservesText = reservesText; self.iconScale = iconScale; self.onFrame = onFrame; self.action = action
    }
    init(id: String, glyph: Glyph, text: String = "", tint: Color, label: String? = nil, action: @escaping () -> Void) {
        self.id = id; self.glyph = glyph; self.text = text; self.tint = tint; self.label = label; self.action = action
    }

    static func fit(fill: Bool, tint: Color, id: String = "douyin.fit", action: @escaping () -> Void) -> DYRailSlot {
        DYRailSlot(id: id, glyph: .fit(inward: !fill), tint: tint, label: fill ? "还原画面" : "铺满全屏", action: action)
    }
}

struct DYRailCapsule: View {
    let slots: [DYRailSlot]
    var blocksTap: () -> Bool = { false }
    var boost: DYBoostControl? = nil
    /// 概念模式的按钮列：胶囊底跟设置「按钮胶囊」走
    var concept = false
    @Environment(\.appTheme) private var theme
    @Environment(\.colorScheme) private var scheme
    @Environment(\.horizontalSizeClass) private var hSize
    @Environment(\.verticalSizeClass) private var vSize
    static let columnWidth: CGFloat = 54
    static let width: CGFloat = 44
    static func width(_ hSize: UserInterfaceSizeClass?) -> CGFloat { width }

    private var railWidth: CGFloat { Self.width(hSize) }
    /// 横屏矮屏（外屏横放等）：收紧行距和带数字的行高，整列不顶出屏幕上沿
    private var short: Bool { vSize == .compact }

    var body: some View {
        VStack(spacing: short ? 4 : theme.media.actionItemSpacing) {
            ForEach(slots.indices, id: \.self) { i in item(slots[i]) }
        }
        .padding(.vertical, short ? 6 : 8)
        .frame(width: railWidth)
        .modifier(DYRailCapsuleBackground(concept: concept))
        .frame(width: Self.columnWidth)
    }

    @ViewBuilder
    private func item(_ slot: DYRailSlot) -> some View {
        let button = Button(action: { if !blocksTap() { slot.action() } }) {
            VStack(spacing: 2) {
                Group {
                    switch slot.glyph {
                    case .fit(let inward):
                        DYFitCornerGlyph(inward: inward)
                            .stroke(slot.tint, style: StrokeStyle(lineWidth: theme.media.actionGlyphStroke, lineCap: .round, lineJoin: .round))
                            .frame(width: theme.media.actionGlyphSize, height: theme.media.actionGlyphSize)
                    case .symbol(let name):
                        Image(systemName: name)
                            .font(.system(size: theme.media.actionGlyphSize * slot.iconScale, weight: .regular, design: .rounded))
                            .foregroundStyle(slot.tint)
                    }
                }
                .frame(width: 34, height: 34)
                if !slot.text.isEmpty {
                    Text(slot.text).font(.caption2.weight(.medium)).monospacedDigit()
                        .foregroundStyle(theme.media.onMediaSecondary.color(for: scheme))
                        .lineLimit(1).minimumScaleFactor(0.7)
                }
            }
            .frame(width: railWidth, height: slot.text.isEmpty && !slot.reservesText ? 36 : (short ? 46 : 50), alignment: .top)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(slot.id)
        if let boost {
            button.modifier(DYHoldBoost(control: boost)).modifier(DYRailSlotLabel(label: slot.label))
                .modifier(DYRailSlotFrame(onFrame: slot.onFrame))
        } else {
            button.modifier(DYRailSlotLabel(label: slot.label)).modifier(DYRailSlotFrame(onFrame: slot.onFrame))
        }
    }
}

private struct DYRailSlotFrame: ViewModifier {
    let onFrame: ((CGRect) -> Void)?
    func body(content: Content) -> some View {
        if let onFrame {
            content.onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { onFrame($0) }
        } else { content }
    }
}

private struct DYRailSlotLabel: ViewModifier {
    let label: String?
    func body(content: Content) -> some View {
        if let label { content.accessibilityLabel(label) } else { content }
    }
}

struct DYRailMoreLabel: View {
    let tint: Color
    @Environment(\.appTheme) private var theme
    @Environment(\.horizontalSizeClass) private var hSize
    var body: some View {
        let d = DYRailCapsule.width(hSize)
        Image(systemName: "ellipsis")
            .font(.system(size: theme.media.moreGlyphSize, weight: .regular, design: .rounded))
            .foregroundStyle(tint)
            .frame(width: d, height: d)
            .contentShape(Circle())
            .ddMediaGlassCircle()
            .frame(width: DYRailCapsule.columnWidth)
    }
}

/// 按钮胶囊 + 下面一颗「更多」：更多弹概念同款对话框（DYMoreBubble）
struct DYRailColumn: View {
    let slots: [DYRailSlot]
    let tint: Color
    let moreID: String
    let more: () -> [DYConceptMoreItem]
    @Environment(\.appTheme) private var theme
    var body: some View {
        VStack(spacing: theme.media.actionGroupSpacing) {
            DYRailCapsule(slots: slots)
            DYMoreBubbleButton(id: moreID, items: more) { DYRailMoreLabel(tint: tint) }
        }
        .themeShadow(.mediaLabel)
    }
}

/// 独立小圆钮按钮列（官方抖音式）：每颗按钮在自己 44pt 的圆形玻璃底上，数字缩在各圆钮正下方，
/// 背景只有一颗颗小圆而不是一整条长胶囊——右侧挡住的画面大幅减少。
/// 高度统一由 `DYDetachedRail` 给出，首页 `rootActionRail` 的占位高度也用它算，
/// 保证「模块入口 → 圆钮列 → 更多」的间距和底部锚点严格一致。
enum DYDetachedRail {
    static let itemSpacing: CGFloat = 8
    static let shortItemSpacing: CGFloat = 4
    static let shortCircle: CGFloat = 38
    static let labelGap: CGFloat = 1
    static let labelSize: CGFloat = 11
    static let shortLabelSize: CGFloat = 10
    /// 圆钮直径（横屏矮屏缩到 38，整列不顶出屏幕上沿）
    static func circle(short: Bool) -> CGFloat { short ? shortCircle : DYRailCapsule.width }
    static func labelHeight(short: Bool) -> CGFloat { short ? 12 : 13 }
    static func itemSpacing(short: Bool) -> CGFloat { short ? shortItemSpacing : itemSpacing }
    /// 一颗「圆钮 + 数字」的高度
    static func itemHeight(short: Bool) -> CGFloat { circle(short: short) + labelGap + labelHeight(short: short) }
    /// 整列高度：n 颗圆钮 + 间距 + 组间距 + 下方「更多」圆钮
    static func columnHeight(slots: Int, short: Bool, groupSpacing: CGFloat) -> CGFloat {
        let n = CGFloat(max(slots, 1))
        return n * itemHeight(short: short) + (n - 1) * itemSpacing(short: short) + groupSpacing + DYRailCapsule.width
    }
}

struct DYCircleRailColumn: View {
    enum Style { case glass, plain }
    let slots: [DYRailSlot]
    var blocksTap: () -> Bool = { false }
    var boost: DYBoostControl? = nil
    /// 简洁 / 极简视频页用官方式无底圆圈：实心图标 + 数字，不挡画面；频道导航仍保留小圆玻璃底。
    var style: Style = .glass
    @Environment(\.appTheme) private var theme
    @Environment(\.colorScheme) private var scheme
    @Environment(\.verticalSizeClass) private var vSize
    private var short: Bool { vSize == .compact }
    private var circle: CGFloat { DYDetachedRail.circle(short: short) }

    var body: some View {
        VStack(spacing: DYDetachedRail.itemSpacing(short: short)) {
            ForEach(slots.indices, id: \.self) { i in item(slots[i]) }
        }
        .frame(width: DYRailCapsule.columnWidth)
    }

    @ViewBuilder
    private func item(_ slot: DYRailSlot) -> some View {
        let button = Button(action: { if !blocksTap() { slot.action() } }) {
            VStack(spacing: DYDetachedRail.labelGap) {
                Group {
                    if style == .plain {
                        glyph(slot)
                            .frame(width: circle, height: circle)
                            .contentShape(Circle())
                    } else {
                        glyph(slot)
                            .frame(width: circle, height: circle)
                            .contentShape(Circle())
                            .ddMediaGlassCircle()
                    }
                }
                if !slot.text.isEmpty {
                    Text(slot.text)
                        .font(.system(size: short ? DYDetachedRail.shortLabelSize : DYDetachedRail.labelSize,
                                      weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(theme.media.onMedia.color(for: scheme).opacity(0.95))
                        .lineLimit(1).minimumScaleFactor(0.65)
                        .frame(height: DYDetachedRail.labelHeight(short: short))
                }
            }
            .frame(width: DYRailCapsule.columnWidth)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(slot.id)
        if let boost {
            button.modifier(DYHoldBoost(control: boost)).modifier(DYRailSlotLabel(label: slot.label))
                .modifier(DYRailSlotFrame(onFrame: slot.onFrame))
        } else {
            button.modifier(DYRailSlotLabel(label: slot.label)).modifier(DYRailSlotFrame(onFrame: slot.onFrame))
        }
    }

    @ViewBuilder
    private func glyph(_ slot: DYRailSlot) -> some View {
        switch slot.glyph {
        case .fit(let inward):
            DYFitCornerGlyph(inward: inward)
                .stroke(slot.tint, style: StrokeStyle(lineWidth: theme.media.actionGlyphStroke, lineCap: .round, lineJoin: .round))
                .frame(width: glyphSize(slot), height: glyphSize(slot))
        case .symbol(let name):
            Image(systemName: name)
                .font(.system(size: glyphSize(slot), weight: style == .plain ? .semibold : .regular, design: .rounded))
                .foregroundStyle(slot.tint)
        }
    }

    /// 圆钮内图标比长胶囊时代小一号（25pt），圆内留白更透气
    private func glyphSize(_ slot: DYRailSlot) -> CGFloat {
        (short ? 22 : 25) * slot.iconScale
    }
}

private struct DYRailCapsuleBackground: ViewModifier {
    let concept: Bool
    func body(content: Content) -> some View {
        if concept { content.ddConceptRailBackground() } else { content.ddMediaGlassCapsule() }
    }
}
