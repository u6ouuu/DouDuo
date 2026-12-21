import SwiftUI

/// v12 全屏沉浸控制层：顶部退出 / 标题 / 更多，底部柔和玻璃控制台（评论、进度条、时间、倍速、弹幕、静音）。
/// 只负责展示与回调；进度从 DDNowPlaying 读取，不新建播放器、不影响滑动手势。
struct DYFullscreenChromeOverlay: View {
    let title: String
    let duration: Double
    let progressStyle: DYFullscreenProgressStyle
    let visible: Bool
    let insets: EdgeInsets
    let elapsed: () -> Double
    let commentCount: Int
    let isMuted: Bool
    let rate: Double
    let danmakuOn: Bool
    let onExit: () -> Void
    let onMore: () -> Void
    let onComments: () -> Void
    let onCycleRate: () -> Void
    let onToggleMute: () -> Void
    let onToggleDanmaku: () -> Void

    private var accentGradient: LinearGradient {
        LinearGradient(colors: [DYV12Palette.accent, DYV12Palette.accentWarm],
                       startPoint: .leading, endPoint: .trailing)
    }

    var body: some View {
        ZStack {
            scrim
                .allowsHitTesting(false)
                .accessibilityHidden(true)

            VStack(spacing: 0) {
                topBar
                Spacer(minLength: 12)
                bottomDeck
            }
            .padding(.leading, max(insets.leading, DYV12Metrics.pagePadding))
            .padding(.trailing, max(insets.trailing, DYV12Metrics.pagePadding))
            .padding(.top, max(insets.top, DYV12Metrics.elementSpacing))
            .padding(.bottom, max(insets.bottom, DYV12Metrics.elementSpacing))
        }
        .opacity(visible ? 1 : 0)
        .allowsHitTesting(visible)
        .accessibilityHidden(!visible)
        .animation(.easeOut(duration: 0.22), value: visible)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("douyin.fullscreen.chrome")
    }

    private var scrim: some View {
        VStack(spacing: 0) {
            LinearGradient(colors: [.black.opacity(0.46), .clear], startPoint: .top, endPoint: .bottom)
                .frame(height: 132)
            Spacer(minLength: 0)
            LinearGradient(colors: [.clear, .black.opacity(0.62)], startPoint: .top, endPoint: .bottom)
                .frame(height: 190)
        }
    }

    private var topBar: some View {
        HStack(spacing: 10) {
            Button(action: onExit) {
                HStack(spacing: 6) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: DYV12Metrics.iconSmall, weight: .bold))
                    Text("退出全屏")
                        .font(.system(size: 14, weight: .semibold))
                        .lineLimit(1)
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 14)
                .frame(height: DYV12Metrics.touchTarget)
                .background(.ultraThinMaterial, in: Capsule())
                .background(Capsule().fill(Color.black.opacity(0.32)))
                .shadow(color: .black.opacity(0.28), radius: 10, y: 5)
                .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("退出全屏")
            .accessibilityIdentifier("douyin.video.landscape.exit")

            if !title.isEmpty {
                Text(title)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.92))
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .shadow(color: .black.opacity(0.55), radius: 4, y: 1)
                    .padding(.horizontal, 2)
            }

            Spacer(minLength: 8)

            Button(action: onMore) {
                Image(systemName: "ellipsis")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: DYV12Metrics.touchTarget, height: DYV12Metrics.touchTarget)
                    .background(.ultraThinMaterial, in: Circle())
                    .background(Circle().fill(Color.black.opacity(0.32)))
                    .shadow(color: .black.opacity(0.28), radius: 10, y: 5)
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("更多")
            .accessibilityIdentifier("douyin.video.fullscreen.more")
        }
    }

    private var bottomDeck: some View {
        VStack(spacing: 10) {
            HStack(spacing: 8) {
                Button(action: onComments) {
                    HStack(spacing: 6) {
                        Image(systemName: "ellipsis.bubble.fill")
                            .font(.system(size: 16, weight: .semibold))
                        Text(DYFormat.count(commentCount))
                            .font(.system(size: 13, weight: .semibold).monospacedDigit())
                            .lineLimit(1)
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .frame(height: DYV12Metrics.touchTarget)
                    .background(Capsule().fill(Color.white.opacity(0.12)))
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("评论 \(commentCount)")
                .accessibilityIdentifier("douyin.fullscreen.comments")

                Spacer(minLength: 6)

                chip(icon: rate == 1 ? "speedometer" : "speedometer",
                     text: rate == 1 ? "倍速" : String(format: "%g×", rate),
                     active: rate != 1, id: "douyin.fullscreen.rate", name: "倍速", action: onCycleRate)
                chip(icon: danmakuOn ? "text.bubble.fill" : "text.bubble",
                     text: nil, active: danmakuOn, id: "douyin.fullscreen.danmaku", name: "弹幕", action: onToggleDanmaku)
                chip(icon: isMuted ? "speaker.slash.fill" : "speaker.wave.2.fill",
                     text: nil, active: isMuted, id: "douyin.fullscreen.mute", name: isMuted ? "取消静音" : "静音", action: onToggleMute)
            }

            DYFullscreenProgressTrack(style: progressStyle,
                                      duration: duration,
                                      accent: accentGradient,
                                      active: visible,
                                      elapsed: elapsed)

            HStack(spacing: 8) {
                Text(dyFullscreenClock(elapsed()))
                    .font(.system(size: 12, weight: .semibold).monospacedDigit())
                    .foregroundStyle(.white.opacity(0.92))
                Spacer(minLength: 8)
                if duration > 0, duration.isFinite {
                    Text(dyFullscreenClock(duration))
                        .font(.system(size: 12, weight: .semibold).monospacedDigit())
                        .foregroundStyle(.white.opacity(0.62))
                } else {
                    Text("LIVE")
                        .font(.system(size: 11, weight: .bold).monospacedDigit())
                        .foregroundStyle(DYV12Palette.accentWarm)
                }
            }
            .shadow(color: .black.opacity(0.45), radius: 2, y: 1)
        }
        .padding(DYV12Metrics.modulePadding)
        .background {
            RoundedRectangle(cornerRadius: DYV12Metrics.cardRadius, style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay {
                    RoundedRectangle(cornerRadius: DYV12Metrics.cardRadius, style: .continuous)
                        .fill(Color.black.opacity(0.28))
                }
                .shadow(color: .black.opacity(0.34), radius: 20, x: 0, y: 10)
                .shadow(color: .black.opacity(0.16), radius: 4, x: 0, y: 2)
        }
        .environment(\.colorScheme, .dark)
    }

    private func chip(icon: String, text: String?, active: Bool, id: String, name: String,
                      action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .semibold))
                if let text {
                    Text(text)
                        .font(.system(size: 13, weight: .semibold).monospacedDigit())
                        .lineLimit(1)
                }
            }
            .foregroundStyle(active ? Color.black.opacity(0.86) : Color.white.opacity(0.94))
            .padding(.horizontal, text == nil ? 0 : 11)
            .frame(minWidth: DYV12Metrics.touchTarget, minHeight: DYV12Metrics.touchTarget)
            .background {
                Capsule().fill(active ? Color.white.opacity(0.94) : Color.white.opacity(0.13))
            }
            .shadow(color: .black.opacity(active ? 0.18 : 0), radius: 7, y: 3)
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(name)
        .accessibilityValue(active ? "开" : "关")
        .accessibilityIdentifier(id)
    }
}

/// 三种进度条样式，全部实时读取播放进度并保持等宽时间显示。
struct DYFullscreenProgressTrack: View {
    let style: DYFullscreenProgressStyle
    let duration: Double
    let accent: LinearGradient
    /// 控制层隐藏时停掉 4Hz 的进度刷新，只保留静态画面，减少无意义重绘与掉帧。
    var active = true
    let elapsed: () -> Double

    var body: some View {
        Group {
            if active {
                TimelineView(.periodic(from: .now, by: 0.25)) { _ in
                    content(cur: max(0, elapsed()))
                }
            } else {
                content(cur: max(0, elapsed()))
            }
        }
    }

    @ViewBuilder
    private func content(cur: Double) -> some View {
        let rawFraction = duration > 0 && duration.isFinite ? max(0, min(1, cur / duration)) : 0
        let frac = CGFloat(rawFraction)
        Group {
            switch style {
            case .capsule:
                capsule(fraction: frac)
            case .line:
                line(fraction: frac)
            case .segmented:
                segmented(fraction: frac)
            }
        }
        .frame(height: 16)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("视频进度")
        .accessibilityValue("\(Int(cur.isFinite ? cur : 0)) / \(Int(duration.isFinite ? duration : 0)) 秒")
        .accessibilityIdentifier("douyin.fullscreen.progress")
    }

    private func capsule(fraction: CGFloat) -> some View {
        GeometryReader { g in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.white.opacity(0.16))
                    .frame(height: 6)
                Capsule()
                    .fill(accent)
                    .frame(width: max(0, g.size.width * fraction), height: 6)
                    .shadow(color: DYV12Palette.accent.opacity(0.55), radius: 6, y: 1)
                Circle()
                    .fill(.white)
                    .frame(width: 14, height: 14)
                    .shadow(color: .black.opacity(0.32), radius: 4, y: 2)
                    .offset(x: max(0, min(g.size.width - 14, g.size.width * fraction - 7)))
            }
            .frame(maxHeight: .infinity)
        }
    }

    private func line(fraction: CGFloat) -> some View {
        GeometryReader { g in
            ZStack(alignment: .leading) {
                Rectangle()
                    .fill(Color.white.opacity(0.2))
                    .frame(height: 2)
                Rectangle()
                    .fill(accent)
                    .frame(width: max(0, g.size.width * fraction), height: 2)
                Circle()
                    .fill(.white)
                    .frame(width: 8, height: 8)
                    .shadow(color: .black.opacity(0.3), radius: 3, y: 1)
                    .offset(x: max(0, min(g.size.width - 8, g.size.width * fraction - 4)))
            }
            .frame(maxHeight: .infinity)
        }
    }

    private func segmented(fraction: CGFloat) -> some View {
        let segments = 22
        return HStack(spacing: 3) {
            ForEach(0..<segments, id: \.self) { i in
                let fill = max(0, min(1, fraction * CGFloat(segments) - CGFloat(i)))
                GeometryReader { g in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.white.opacity(0.18))
                        if fill > 0 {
                            Capsule()
                                .fill(accent)
                                .frame(width: max(2, g.size.width * fill))
                        }
                    }
                }
                .frame(height: 5)
            }
        }
        .frame(maxHeight: .infinity)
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
