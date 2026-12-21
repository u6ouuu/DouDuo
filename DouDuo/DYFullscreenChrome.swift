import SwiftUI
import UIKit

/// 全屏层可能被父视图铺满到边缘导致 GeometryReader 读到 0 安全区；用窗口真实安全区兜底并叠加最小边距。
private func dyResolvedFullscreenInsets(_ fallback: EdgeInsets) -> EdgeInsets {
    guard let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene })
        .first(where: { $0.activationState == .foregroundActive }),
          let window = scene.windows.first(where: \.isKeyWindow) ?? scene.windows.first else { return fallback }
    let s = window.safeAreaInsets
    return EdgeInsets(top: max(fallback.top, s.top), leading: max(fallback.leading, s.left),
                      bottom: max(fallback.bottom, s.bottom), trailing: max(fallback.trailing, s.right))
}

/// 全屏拖动进度用的轻量共享状态：只让控制层随拖动刷新，不触发整页视频视图重排。
@MainActor final class DYFullscreenScrubState: ObservableObject {
    @Published var time: Double?
}

/// v13 全屏沉浸控制层：整体缩小、上移次要按钮。
/// 顶部：退出 / 标题 / 评论 / 倍速 / 弹幕 / 静音 / 更多；底部：唯一一条可拖动进度条 + 等宽时间。
struct DYFullscreenChromeOverlay: View {
    let title: String
    let duration: Double
    let visible: Bool
    let insets: EdgeInsets
    let elapsed: () -> Double
    let commentCount: Int
    let isMuted: Bool
    let rate: Double
    let danmakuOn: Bool
    @ObservedObject var scrub: DYFullscreenScrubState
    let onExit: () -> Void
    let onMore: () -> Void
    let onComments: () -> Void
    let onRate: (Double) -> Void
    let onInteract: () -> Void
    let onToggleMute: () -> Void
    let onToggleDanmaku: () -> Void
    let onScrubBegan: () -> Void
    let onScrubEnded: (Double) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var dragFraction: CGFloat?
    @State private var ratePickerOpen = false

    private var accentGradient: LinearGradient {
        LinearGradient(colors: [DYV12Palette.accent, DYV12Palette.accentWarm],
                       startPoint: .leading, endPoint: .trailing)
    }

    private var safeInsets: EdgeInsets { dyResolvedFullscreenInsets(insets) }

    private var shownTime: Double {
        if let dragFraction { return Double(dragFraction) * max(0, duration) }
        if let t = scrub.time { return t }
        return max(0, elapsed())
    }

    var body: some View {
        ZStack {
            scrim
                .allowsHitTesting(false)
                .accessibilityHidden(true)

            VStack(spacing: 0) {
                topBar
                Spacer(minLength: 8)
                bottomDeck
            }
            .padding(.leading, safeInsets.leading + 24)
            .padding(.trailing, safeInsets.trailing + 24)
            .padding(.top, safeInsets.top + 20)
            .padding(.bottom, safeInsets.bottom + 24)
        }
        .overlay(alignment: .topTrailing) {
            if ratePickerOpen {
                DYFullscreenRateStrip(rate: rate) { picked in
                    onRate(picked)
                    withAnimation(reduceMotion ? nil : .easeOut(duration: 0.16)) { ratePickerOpen = false }
                    onInteract()
                }
                .padding(.trailing, safeInsets.trailing + 24)
                .padding(.top, safeInsets.top + 64)
                .transition(.opacity.combined(with: .scale(scale: 0.96, anchor: .topTrailing)))
            }
        }
        .opacity(visible ? 1 : 0)
        .allowsHitTesting(visible)
        .accessibilityHidden(!visible)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.18), value: visible)
        .onChange(of: visible) { _, now in
            if !now { ratePickerOpen = false }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("douyin.fullscreen.chrome")
    }

    private var scrim: some View {
        VStack(spacing: 0) {
            LinearGradient(colors: [.black.opacity(0.44), .clear], startPoint: .top, endPoint: .bottom)
                .frame(height: 96)
            Spacer(minLength: 0)
            LinearGradient(colors: [.clear, .black.opacity(0.56)], startPoint: .top, endPoint: .bottom)
                .frame(height: 112)
        }
    }

    private var topBar: some View {
        HStack(spacing: 6) {
            Button(action: onExit) {
                HStack(spacing: 4) {
                    Image(systemName: "arrow.down.right.and.arrow.up.left")
                        .font(.system(size: 12, weight: .bold))
                    Text("退出")
                        .font(.system(size: 13, weight: .semibold))
                        .lineLimit(1)
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 10)
                .frame(height: 32)
                .background(Capsule().fill(Color.black.opacity(0.44)))
                .overlay(Capsule().strokeBorder(Color.white.opacity(0.12), lineWidth: 0.5))
                .frame(height: 40)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("退出全屏")
            .accessibilityIdentifier("douyin.video.landscape.exit")

            if !title.isEmpty {
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.92))
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .shadow(color: .black.opacity(0.55), radius: 3, y: 1)
                    .padding(.horizontal, 2)
                    .layoutPriority(-1)
            }

            Spacer(minLength: 4)

            topChip(icon: "ellipsis.bubble", text: DYFormat.count(commentCount),
                    active: false, id: "douyin.fullscreen.comments", name: "评论 \(commentCount)",
                    action: onComments)
            topChip(icon: "speedometer", text: rate == 1 ? "1.0×" : String(format: "%g×", rate),
                    active: rate != 1 || ratePickerOpen, id: "douyin.fullscreen.rate", name: "倍速") {
                onInteract()
                withAnimation(reduceMotion ? nil : .snappy(duration: 0.22)) { ratePickerOpen.toggle() }
            }
            topChip(icon: "", text: nil,
                    glyph: AnyView(DYDanmakuGlyph(size: 15,
                                                  color: danmakuOn ? Color.black.opacity(0.86) : Color.white.opacity(0.95))),
                    active: danmakuOn, id: "douyin.fullscreen.danmaku", name: "弹幕",
                    action: onToggleDanmaku)
            topChip(icon: isMuted ? "speaker.slash.fill" : "speaker.wave.2.fill", text: nil,
                    active: isMuted, id: "douyin.fullscreen.mute",
                    name: isMuted ? "取消静音" : "静音", action: onToggleMute)
            topChip(icon: "ellipsis", text: nil, active: false,
                    id: "douyin.video.fullscreen.more", name: "更多", action: onMore)
        }
    }

    private func topChip(icon: String, text: String?, glyph: AnyView? = nil, active: Bool, id: String, name: String,
                         action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 4) {
                if let glyph {
                    glyph
                } else {
                    Image(systemName: icon)
                        .font(.system(size: 14, weight: .semibold))
                }
                if let text {
                    Text(text)
                        .font(.system(size: 12, weight: .semibold).monospacedDigit())
                        .lineLimit(1)
                }
            }
            .foregroundStyle(active ? Color.black.opacity(0.86) : Color.white.opacity(0.95))
            .padding(.horizontal, text == nil ? 0 : 9)
            .frame(minWidth: 34, minHeight: 34)
            .background {
                Capsule().fill(active ? Color.white.opacity(0.94) : Color.black.opacity(0.42))
            }
            .overlay(Capsule().strokeBorder(Color.white.opacity(active ? 0 : 0.12), lineWidth: 0.5))
            .frame(minWidth: 40, minHeight: 40)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .fixedSize(horizontal: true, vertical: false)
        .accessibilityLabel(name)
        .accessibilityValue(active ? "开" : "关")
        .accessibilityIdentifier(id)
    }

    private var bottomDeck: some View {
        VStack(spacing: 2) {
            DYFullscreenProgressTrack(duration: duration,
                                      accent: accentGradient,
                                      active: visible,
                                      elapsed: elapsed,
                                      scrubTime: scrub.time,
                                      dragFraction: $dragFraction,
                                      onScrubBegan: onScrubBegan,
                                      onScrubEnded: onScrubEnded)

            HStack(spacing: 8) {
                Text(dyFullscreenClock(shownTime))
                    .font(.system(size: 11, weight: .semibold).monospacedDigit())
                    .foregroundStyle(.white.opacity(0.92))
                Spacer(minLength: 8)
                if duration > 0, duration.isFinite {
                    Text(dyFullscreenClock(duration))
                        .font(.system(size: 11, weight: .semibold).monospacedDigit())
                        .foregroundStyle(.white.opacity(0.62))
                } else {
                    Text("LIVE")
                        .font(.system(size: 10, weight: .bold).monospacedDigit())
                        .foregroundStyle(DYV12Palette.accentWarm)
                }
            }
            .padding(.horizontal, 4)
            .shadow(color: .black.opacity(0.45), radius: 2, y: 1)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color.black.opacity(0.42))
                .overlay {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.08), lineWidth: 0.5)
                }
        }
        .environment(\.colorScheme, .dark)
    }
}

/// 全屏顶部倍速按钮展开的紧凑档位条：避免全屏菜单重复显示倍速行，选中档位高亮。
private struct DYFullscreenRateStrip: View {
    let rate: Double
    let onPick: (Double) -> Void
    private let speeds: [Double] = [0.5, 0.75, 1.0, 1.25, 1.5, 2.0, 3.0]
    private let accent = Color(red: 1.0, green: 0.20, blue: 0.33)

    private func label(_ v: Double) -> String {
        v == v.rounded() ? String(format: "%.1f×", v) : String(format: "%g×", v)
    }

    var body: some View {
        HStack(spacing: 2) {
            ForEach(speeds, id: \.self) { v in
                let on = abs(v - rate) < 0.01
                Button { onPick(v) } label: {
                    Text(label(v))
                        .font(.system(size: 12, weight: on ? .bold : .medium).monospacedDigit())
                        .foregroundStyle(on ? accent : Color.white.opacity(0.82))
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                        .padding(.horizontal, 6)
                        .frame(height: 30)
                        .background(Capsule().fill(on ? accent.opacity(0.22) : Color.clear))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(label(v))
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 4)
        .background(Capsule().fill(Color.black.opacity(0.72)))
        .overlay(Capsule().strokeBorder(Color.white.opacity(0.12), lineWidth: 0.5))
        .fixedSize(horizontal: true, vertical: false)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("douyin.fullscreen.rate.picker")
    }
}

/// 唯一保留的胶囊式进度条：实时读取播放进度，支持直接按住拖动 seek，时间等宽显示。
struct DYFullscreenProgressTrack: View {
    let duration: Double
    let accent: LinearGradient
    /// 控制层隐藏时停掉 4Hz 的进度刷新，只保留静态画面，减少无意义重绘与掉帧。
    var active = true
    let elapsed: () -> Double
    let scrubTime: Double?
    @Binding var dragFraction: CGFloat?
    let onScrubBegan: () -> Void
    let onScrubEnded: (Double) -> Void

    private var canSeek: Bool { duration > 0 && duration.isFinite }

    private func fraction(cur: Double) -> CGFloat {
        guard canSeek else { return 0 }
        return CGFloat(max(0, min(1, cur / duration)))
    }

    private var shownSeconds: Double {
        let base = max(0, scrubTime ?? elapsed())
        return base.isFinite ? base : 0
    }

    private var track: some View {
        GeometryReader { g in
            let width = max(g.size.width, 1)
            let cur = dragFraction.map { Double($0) * max(0, duration) } ?? (scrubTime ?? max(0, elapsed()))
            let frac = fraction(cur: cur)
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.white.opacity(0.18))
                    .frame(height: 4)
                Capsule()
                    .fill(accent)
                    .frame(width: max(0, width * frac), height: 4)
                Circle()
                    .fill(.white)
                    .frame(width: 12, height: 12)
                    .shadow(color: .black.opacity(0.3), radius: 3, y: 1)
                    .offset(x: max(0, min(width - 12, width * frac - 6)))
            }
            .frame(maxHeight: .infinity)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0, coordinateSpace: .local)
                    .onChanged { v in
                        guard canSeek else { return }
                        let dx = v.translation.width
                        let dy = v.translation.height
                        // 拖动开始需要明显横向位移（6pt，且横向大于纵向）：纯上滑 / 下拉控制中心不触发 scrub 与预览
                        if dragFraction == nil {
                            guard abs(dx) >= 6, abs(dx) > abs(dy) else { return }
                            onScrubBegan()
                        }
                        let f = min(1, max(0, v.location.x / width))
                        dragFraction = f
                    }
                    .onEnded { v in
                        guard canSeek else { dragFraction = nil; return }
                        guard dragFraction != nil else { return }   // 未达到起拖阈值：不 seek、不弹预览
                        let f = min(1, max(0, v.location.x / width))
                        dragFraction = f
                        onScrubEnded(Double(f) * duration)
                        dragFraction = nil
                    }
            )
        }
    }

    var body: some View {
        Group {
            if active, dragFraction == nil, scrubTime == nil {
                TimelineView(.periodic(from: .now, by: 0.25)) { _ in
                    track
                }
            } else {
                track
            }
        }
        .frame(height: 26)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("视频进度，可左右拖动调整")
        .accessibilityValue("\(Int(shownSeconds)) / \(Int(duration.isFinite ? max(0, duration) : 0)) 秒")
        .accessibilityAdjustableAction { direction in
            guard canSeek else { return }
            let base = scrubTime ?? max(0, elapsed())
            let step = max(1, duration * 0.02)
            let target: Double
            switch direction {
            case .increment: target = min(duration, base + step)
            case .decrement: target = max(0, base - step)
            @unknown default: return
            }
            onScrubBegan()
            onScrubEnded(target)
        }
        .accessibilityIdentifier("douyin.fullscreen.progress")
    }
}

/// 全屏横屏时使用的内嵌菜单层：固定右上角面板 + 点击遮罩 / 右上角关闭键，任意横竖屏都能退出。
struct DYFullscreenMoreLayer: View {
    let items: [DYConceptMoreItem]
    let insets: EdgeInsets
    let onRate: (Double) -> Void
    let onClose: () -> Void
    var showsSpeed = false
    var compact = true

    var body: some View {
        GeometryReader { geo in
            let safe = dyResolvedFullscreenInsets(insets)
            let panelWidth = min(620, max(320, geo.size.width - safe.leading - safe.trailing - 48))
            let bottomPad = safe.bottom + 14
            let maxPanelHeight = max(170, geo.size.height - safe.top - bottomPad - 54)
            ZStack(alignment: .bottom) {
                Color.black.opacity(0.46)
                    .ignoresSafeArea()
                    .contentShape(Rectangle())
                    .onTapGesture(perform: onClose)
                    .accessibilityHidden(true)

                // 全屏「更多」改成跟倍速条一致的底部弹出面板：视频画面留在上方，
                // 内容区在底部横向展开，横屏也能一屏点全、不遮挡顶部控件。
                DYUpstreamMoreSheet(items: items, onRate: onRate, onClose: onClose,
                                    showsSpeed: showsSpeed, compact: compact)
                    .frame(maxWidth: panelWidth)
                    .frame(maxHeight: maxPanelHeight)
                    .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 26, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.10), lineWidth: 0.5)
                    }
                    .padding(.horizontal, 24)
                    .padding(.bottom, bottomPad)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
            .ignoresSafeArea()
        }
        .transition(.opacity)
        .accessibilityIdentifier("douyin.more.fullscreenLayer")
    }
}

func dyFullscreenClock(_ value: Double) -> String {
    guard value.isFinite, value > 0 else { return "00:00" }
    let total = Int(value.rounded(.down))
    let h = total / 3600
    let m = (total % 3600) / 60
    let s = total % 60
    return h > 0 ? String(format: "%d:%02d:%02d", h, m, s) : String(format: "%02d:%02d", m, s)
}