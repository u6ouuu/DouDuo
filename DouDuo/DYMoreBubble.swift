import SwiftUI
import UIKit

// MARK: - 全家共用的「更多」对话框

/// 所有模式的「更多」都弹这一个：和概念导航胶囊的「更多」同一个样子（玻璃底、三列图标格、尖角指着按钮）。
/// 挂在独立窗口里，任何模式、任何位置的「更多」按钮都能弹，不受所在视图裁剪。
/// 按钮在屏幕右侧：对话框放按钮左边、尖角指过去；按钮在左边 / 底栏：放按钮上方。
@MainActor enum DYMoreBubble {
    private static var window: UIWindow?
    private static let model = DYMoreBubbleModel()

    static func toggle(anchor: CGRect, title: String = "更多", items: @escaping () -> [DYConceptMoreItem]) {
        if model.open { close(); return }
        install()
        model.anchor = anchor
        model.title = title
        model.provider = items
        model.items = items()
        window?.isHidden = false
        DYLiveModel.log("DDMORE open n=\(model.items.count)")
        withAnimation(.spring(response: 0.34, dampingFraction: 0.55)) { model.open = true }
    }

    static func close() {
        guard model.open else { return }
        withAnimation(.easeIn(duration: 0.16)) { model.open = false }
        Task {
            try? await Task.sleep(for: .milliseconds(220))
            if !model.open { window?.isHidden = true }
        }
    }

    /// 开关类格子点完：按新状态重画（开关留着面板方便连着调）
    static func refresh() {
        guard let p = model.provider else { return }
        model.items = p()
    }

    private static func install() {
        if let window, window.windowScene?.activationState == .foregroundActive { return }
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        guard let scene = scenes.first(where: { $0.activationState == .foregroundActive }) ?? scenes.first else { return }
        let w = UIWindow(windowScene: scene)
        w.windowLevel = .alert - 1   // 轻提示（.alert + 1）仍在它上面
        w.backgroundColor = .clear
        let host = DYMoreBubbleHost(rootView: DYMoreBubbleView(model: model))
        host.view.backgroundColor = .clear
        w.rootViewController = host
        w.isHidden = true
        window = w
    }
}

@MainActor @Observable final class DYMoreBubbleModel {
    var open = false
    var anchor: CGRect = .zero
    var title = "更多"
    var items: [DYConceptMoreItem] = []
    @ObservationIgnored var provider: (() -> [DYConceptMoreItem])?
}

/// 对话框窗口在最上层时由它回答状态栏：跟着主界面的策略走
private final class DYMoreBubbleHost: UIHostingController<DYMoreBubbleView> {
    override var prefersStatusBarHidden: Bool { DDStatusBarPolicy.shared.hidden }
    override var preferredStatusBarUpdateAnimation: UIStatusBarAnimation { .none }
}

struct DYMoreBubbleView: View {
    let model: DYMoreBubbleModel
    @Environment(\.appTheme) private var theme
    @Environment(\.colorScheme) private var scheme

    private static var width: CGFloat { DYConceptMetrics.moreTile * 3 + 8 * 2 + 32 }

    var body: some View {
        GeometryReader { geo in
            let a = model.anchor
            let side = a.midX > geo.size.width * 0.6
            let tail: CGFloat = side ? DYConceptMetrics.bubbleTail : 0
            let w = Self.width + tail
            // 右侧：尖角对着按钮中线；放不下就整体往上挪
            let bottomY = side ? min(geo.size.height - 8, a.midY + DYConceptMetrics.bubbleTailBottom) : a.minY - 8
            let tailBottom = side ? bottomY - a.midY : 0
            let x = side ? a.minX - 4 - w : min(max(8, a.midX - w / 2), geo.size.width - w - 8)
            ZStack(alignment: .bottomLeading) {
                if model.open {
                    Color.black.opacity(0.18)
                        .contentShape(Rectangle())
                        .onTapGesture { DYMoreBubble.close() }
                        .transition(.opacity)
                        .accessibilityHidden(true)
                    panel(tail: tail, tailBottom: tailBottom)
                        .frame(width: w)
                        .padding(.leading, max(0, x))
                        .padding(.bottom, max(0, geo.size.height - bottomY))
                        .transition(.asymmetric(
                            insertion: .scale(scale: 0.1, anchor: side ? .bottomTrailing : .bottom).combined(with: .opacity),
                            removal: .scale(scale: 0.3, anchor: side ? .bottomTrailing : .bottom).combined(with: .opacity)))
                }
            }
            .frame(width: geo.size.width, height: geo.size.height, alignment: .bottomLeading)
        }
        .ignoresSafeArea()
        .sensoryFeedback(trigger: model.open) { _, open in
            open ? .impact(weight: .medium, intensity: 0.8) : .impact(weight: .light, intensity: 0.5)
        }
    }

    private func panel(tail: CGFloat, tailBottom: CGFloat) -> some View {
        let columns = Array(repeating: GridItem(.fixed(DYConceptMetrics.moreTile), spacing: 8), count: 3)
        return VStack(alignment: .trailing, spacing: 10) {
            HStack {
                Text(model.title).font(.headline).foregroundStyle(theme.media.onMedia.color(for: scheme))
                Spacer()
                Button { DYMoreBubble.close() } label: {
                    Image(systemName: "xmark").font(.system(size: 13, weight: .bold))
                        .foregroundStyle(theme.media.onMediaSecondary.color(for: scheme))
                        .frame(width: 30, height: 30).contentShape(Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("收起")
                .accessibilityIdentifier("douyin.more.close")
            }
            .padding(.leading, 6)
            LazyVGrid(columns: columns, spacing: 8) {
                ForEach(model.items) { item in tile(item) }
            }
        }
        .padding(DYV12Metrics.modulePadding)
        .padding(.trailing, tail)
        .ddGlassEffect(.regular.tint(Color.black.opacity(0.6)),
                     in: DYSpeechBubble(radius: 20, tail: tail, tailBottom: tailBottom))
        .environment(\.colorScheme, .dark)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("douyin.morePanel")
    }

    private func tile(_ item: DYConceptMoreItem) -> some View {
        let on = item.isOn == true
        let accent = theme.accent.color(for: scheme)
        return Button {
            if item.closes { DYMoreBubble.close() }
            item.action()
            if let was = item.isOn, !DYConceptMoreItem.selfAnnouncing.contains(item.id) { DYActionHUD.toggled(item.title, !was) }
            if !item.closes { DispatchQueue.main.async { DYMoreBubble.refresh() } }
        } label: {
            VStack(spacing: 6) {
                Image(systemName: item.icon)
                    .font(.system(size: 24, weight: .medium, design: .rounded))
                    .foregroundStyle(on ? accent : theme.media.onMedia.color(for: scheme))
                    .frame(width: DYV12Metrics.iconLarge, height: DYV12Metrics.iconLarge)
                    .background {
                        RoundedRectangle(cornerRadius: DYV12Metrics.tileInnerRadius, style: .continuous)
                            .fill(on ? accent.opacity(0.24) : theme.media.onMedia.color(for: scheme).opacity(0.10))
                            .shadow(color: .black.opacity(0.18), radius: 6, x: 0, y: 3)
                    }
                Text(item.title)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(theme.media.onMedia.color(for: scheme).opacity(on ? 1 : 0.86))
                    .lineLimit(1).minimumScaleFactor(0.8)
            }
            .frame(width: DYConceptMetrics.moreTile, height: 92)
            .background {
                RoundedRectangle(cornerRadius: DYV12Metrics.tileRadius, style: .continuous)
                    .fill(on ? accent.opacity(0.12) : Color.white.opacity(scheme == .dark ? 0.055 : 0.08))
                    .shadow(color: .black.opacity(0.18), radius: 10, x: 0, y: 5)
            }
            .contentShape(RoundedRectangle(cornerRadius: DYV12Metrics.tileRadius, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(item.title)
        .accessibilityValue(item.isOn.map { $0 ? "开" : "关" } ?? "")
        .accessibilityIdentifier(item.id)
    }
}

/// 弹 DYMoreBubble 的按钮：记住自己在屏幕上的位置，对话框的尖角指着它
struct DYMoreBubbleButton<Label: View>: View {
    var id = "douyin.more"
    var title = "更多"
    let items: () -> [DYConceptMoreItem]
    @ViewBuilder let label: () -> Label
    @State private var frame: CGRect = .zero
    var body: some View {
        Button { DYMoreBubble.toggle(anchor: frame, title: title, items: items) } label: { label() }
            .buttonStyle(.plain)
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { frame = $0 }
            .accessibilityLabel("更多")
            .accessibilityIdentifier(id)
    }
}


// MARK: - v8 抖音新版底部「更多」菜单（默认/简洁/极简 长按屏幕中间呼出）

private struct DYSheetBlurBackground: UIViewRepresentable {
    func makeUIView(context: Context) -> UIVisualEffectView {
        let v = UIVisualEffectView(effect: UIBlurEffect(style: .systemUltraThinMaterialDark))
        v.backgroundColor = UIColor(white: 0.06, alpha: 0.55)
        return v
    }
    func updateUIView(_ uiView: UIVisualEffectView, context: Context) {}
}

/// 抖音新版长按菜单：底部毛玻璃抽屉 + 顶部 4 列分隔长卡片 + 3 列圆角方块卡片 + 底部列表卡片（倍速胶囊行 / 普通行）
struct DYUpstreamMoreSheet: View {
    let items: [DYConceptMoreItem]
    let onRate: (Double) -> Void
    let onClose: () -> Void
    @AppStorage("douyin_playback_rate_v1") private var rate = 1.0

    private let accent = Color(red: 1.0, green: 0.20, blue: 0.31)
    private let speeds: [Double] = [0.5, 0.75, 1.0, 1.25, 1.5, 2.0, 3.0]
    private let cardFill = Color.white.opacity(0.09)

    private func find(_ id: String) -> DYConceptMoreItem? { items.first { $0.id == id } }

    private var topItems: [DYConceptMoreItem] {
        var out: [DYConceptMoreItem] = []
        if let s = find("douyin.more.search") { out.append(s) }
        if let v = find("douyin.copy.caption") { out.append(v) }
        if let v = find("douyin.save") { out.append(v) }
        if let v = find(DYVideoFit.moreIdentifier) { out.append(v) }
        if out.count < 4, let v = find("douyin.quick.bgplay") { out.append(v) }
        return Array(out.prefix(4))
    }
    private var topIDs: Set<String> { Set(topItems.map(\.id)) }
    private var tileItems: [DYConceptMoreItem] {
        let reserved: Set<String> = ["douyin.dislike", "douyin.settings", "douyin.quick.speed"]
        return items.filter { !topIDs.contains($0.id) && !reserved.contains($0.id) }
    }
    private var speedItem: DYConceptMoreItem? { find("douyin.quick.speed") }
    private var listItems: [DYConceptMoreItem] {
        items.filter { $0.id == "douyin.dislike" || $0.id == "douyin.settings" }
    }

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 10) {
                if !topItems.isEmpty { topCard }
                if !tileItems.isEmpty { tileGrid }
                if speedItem != nil || !listItems.isEmpty { listCard }
            }
            .padding(.horizontal, 16)
            // 顶部给系统拖动指示条留位，去掉「更多」标题和关闭钮后不再留多余空带
            .padding(.top, 26)
            .padding(.bottom, 12)
        }
        .background(DYSheetBlurBackground().ignoresSafeArea())
        .environment(\.colorScheme, .dark)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("douyin.morePanel")
    }

    private var topCard: some View {
        HStack(spacing: 0) {
            ForEach(Array(topItems.enumerated()), id: \.element.id) { idx, item in
                if idx > 0 {
                    Rectangle().fill(Color.white.opacity(0.10)).frame(width: 1, height: 36)
                }
                sheetButton(item, height: 76) {
                    VStack(spacing: 8) {
                        Image(systemName: item.icon)
                            .font(.system(size: 28, weight: .regular))
                            .foregroundStyle(color(item))
                        Text(item.title)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(color(item).opacity(item.isOn == true ? 1 : 0.92))
                            .lineLimit(1).minimumScaleFactor(0.8)
                    }
                    .frame(maxWidth: .infinity)
                }
                .accessibilityValue(item.isOn.map { $0 ? "开" : "关" } ?? "")
            }
        }
        .frame(height: 78)
        .background {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(cardFill)
                .shadow(color: .black.opacity(0.20), radius: 14, x: 0, y: 7)
        }
    }

    private var tileGrid: some View {
        let cols = Array(repeating: GridItem(.flexible(), spacing: 8), count: 3)
        return LazyVGrid(columns: cols, spacing: 8) {
            ForEach(tileItems) { item in
                sheetButton(item, height: 88) {
                    VStack(spacing: 8) {
                        Image(systemName: item.icon)
                            .font(.system(size: DYV12Metrics.iconRegular, weight: .regular))
                            .foregroundStyle(color(item))
                        Text(item.title)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(color(item).opacity(item.isOn == true ? 1 : 0.92))
                            .lineLimit(1).minimumScaleFactor(0.8)
                    }
                    .frame(maxWidth: .infinity)
                }
                .background {
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(item.isOn == true ? accent.opacity(0.20) : cardFill)
                        .shadow(color: .black.opacity(0.18), radius: 10, x: 0, y: 5)
                }
                .accessibilityValue(item.isOn.map { $0 ? "开" : "关" } ?? "")
            }
        }
    }

    private var listCard: some View {
        VStack(spacing: 0) {
            if speedItem != nil {
                HStack(spacing: 8) {
                    Image(systemName: "speedometer")
                        .font(.system(size: 19, weight: .regular))
                        .foregroundStyle(.white)
                        .frame(width: 26)
                    Text("倍速")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(.white)
                    Spacer(minLength: 4)
                    HStack(spacing: 0) {
                        ForEach(speeds, id: \.self) { v in
                            Button { onRate(v) } label: {
                                Text(v == 1 ? "1.0" : String(format: "%g", v))
                                    .font(.system(size: 12, weight: abs(v - rate) < 0.01 ? .bold : .medium).monospacedDigit())
                                    .foregroundStyle(abs(v - rate) < 0.01 ? accent : Color.white.opacity(0.55))
                                    .lineLimit(1)
                                    .fixedSize(horizontal: true, vertical: false)
                                    .padding(.horizontal, 3)
                                    .frame(minWidth: 22, minHeight: 34)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .fixedSize(horizontal: true, vertical: false)
                    .layoutPriority(1)
                }
                .padding(.horizontal, 14)
                .frame(height: 54)
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier("douyin.quick.speed")
                if !listItems.isEmpty { divider }
            }
            ForEach(Array(listItems.enumerated()), id: \.element.id) { idx, item in
                if idx > 0 { divider }
                sheetButton(item, height: 50) {
                    HStack(spacing: 12) {
                        Image(systemName: item.icon)
                            .font(.system(size: 19, weight: .regular))
                            .foregroundStyle(.white)
                            .frame(width: 26)
                        Text(item.title)
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(.white)
                        Spacer()
                        if item.id == "douyin.settings" {
                            Image(systemName: "chevron.right")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(.white.opacity(0.4))
                        }
                    }
                    .padding(.horizontal, 14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
        .background {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(cardFill)
                .shadow(color: .black.opacity(0.20), radius: 14, x: 0, y: 7)
        }
    }

    private var divider: some View {
        Rectangle().fill(Color.white.opacity(0.08)).frame(height: 0.6).padding(.horizontal, 14)
    }

    private func color(_ item: DYConceptMoreItem) -> Color {
        item.isOn == true ? accent : .white
    }

    private func sheetButton<C: View>(_ item: DYConceptMoreItem, height: CGFloat, @ViewBuilder content: () -> C) -> some View {
        Button {
            if item.closes {
                onClose()
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { item.action() }
            } else {
                item.action()
            }
        } label: {
            content().frame(height: height).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(item.title)
        .accessibilityIdentifier(item.id)
    }
}
