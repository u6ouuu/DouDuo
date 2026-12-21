import SwiftUI

/// 直播间自绘「更多」底部面板：固定浮层、不随直播页刷新/翻页手势抖动；打开期间父级锁住换台。
/// 横竖屏共用同一套内容，高度受屏幕约束，内容多时在面板内滚动。
struct DYLiveMoreSheet: View {
    @Environment(\.appTheme) private var theme
    @Environment(\.colorScheme) private var scheme
    @ObservedObject var model: DYLiveModel
    @Binding var flyDanmakuOn: Bool
    @Binding var floatDanmaku: Bool
    @Binding var bigDanmakuFont: Bool
    @Binding var backgroundSound: Bool
    let isLandscape: Bool
    let splitRole: DYLiveLayoutToggleRole
    let onClose: () -> Void
    let onClean: () -> Void
    let onOrientation: () -> Void
    let onSplit: () -> Void
    let onRetry: () -> Void
    let onGift: () -> Void

    private let card = Color.white.opacity(0.075)
    private var accent: Color { theme.accent.color(for: scheme) }

    var body: some View {
        VStack(spacing: 0) {
            Capsule().fill(.white.opacity(0.28)).frame(width: 36, height: 5)
                .padding(.top, 8).padding(.bottom, 4)
            HStack(spacing: 8) {
                Text("更多")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white)
                Spacer(minLength: 4)
                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(.white.opacity(0.9))
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(DYPressButtonStyle())
                .accessibilityLabel("关闭菜单")
                .accessibilityIdentifier("live.more.close")
            }
            .padding(.leading, 18).padding(.trailing, 4)
            .frame(height: 40)

            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 10) {
                    VStack(spacing: 0) {
                        actionRow("清屏", icon: "rectangle", id: "live.room.clean", action: onClean)
                        divider
                        actionRow(isLandscape ? "退出横屏" : "横屏观看",
                                  icon: isLandscape ? "rectangle.portrait" : "rectangle.landscape.rotate",
                                  id: "live.room.landscape.menu", action: onOrientation)
                        if splitRole != .hidden {
                            divider
                            actionRow(splitRole == .restoreSplit ? "整屏" : "分屏",
                                      icon: splitRole == .restoreSplit ? "rectangle.expand.vertical" : "rectangle.split.1x2",
                                      id: "live.room.split", action: onSplit)
                        }
                        divider
                        actionRow("重新连接", icon: "arrow.clockwise", id: "live.room.reconnect", action: onRetry)
                        divider
                        actionRow("官网互动（礼物）", icon: "gift.fill", id: "live.room.gift", action: onGift)
                    }
                    .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(card))

                    VStack(spacing: 0) {
                        toggleRow("横屏弹幕", glyph: true, id: "live.room.flyDanmaku", isOn: $flyDanmakuOn)
                        divider
                        toggleRow("飘屏弹幕", icon: "captions.bubble", id: "live.room.floatDanmaku", isOn: $floatDanmaku)
                        divider
                        toggleRow("弹幕大字", icon: "textformat.size", id: "live.room.bigDanmakuFont", isOn: $bigDanmakuFont)
                        divider
                        toggleRow("静音", icon: "speaker.slash", id: "live.room.muted", isOn: $model.muted)
                        divider
                        toggleRow("后台播放", icon: "speaker.wave.2", id: "live.room.backgroundSound", isOn: $backgroundSound)
                    }
                    .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(card))

                    qualityCard
                }
                .padding(.horizontal, 12)
                .padding(.top, 2)
                .padding(.bottom, 12)
            }
        }
        .background { Color(red: 0.075, green: 0.075, blue: 0.085).opacity(0.97) }
        .environment(\.colorScheme, .dark)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("live.morePanel")
    }

    private var divider: some View {
        Rectangle().fill(Color.white.opacity(0.07)).frame(height: 0.5).padding(.leading, 44)
    }

    private func leadingIcon(_ icon: String?, glyph: Bool) -> some View {
        Group {
            if glyph {
                DYDanmakuGlyph(size: 17, color: .white.opacity(0.92))
            } else {
                Image(systemName: icon ?? "ellipsis")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(.white.opacity(0.88))
            }
        }
        .frame(width: 22, height: 22)
    }

    private func actionRow(_ title: String, icon: String?, id: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 10) {
                leadingIcon(icon, glyph: false)
                Text(title).font(.system(size: 15)).foregroundStyle(.white)
                Spacer(minLength: 8)
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.35))
            }
            .padding(.horizontal, 12)
            .frame(minHeight: 46)
            .contentShape(Rectangle())
        }
        .buttonStyle(DYPressButtonStyle(scale: 0.98))
        .accessibilityIdentifier(id)
    }

    private func toggleRow(_ title: String, icon: String? = nil, glyph: Bool = false,
                           id: String, isOn: Binding<Bool>) -> some View {
        Button {
            withAnimation(.easeOut(duration: 0.16)) { isOn.wrappedValue.toggle() }
            DYHaptics.selection()
        } label: {
            HStack(spacing: 10) {
                leadingIcon(icon, glyph: glyph)
                Text(title).font(.system(size: 15)).foregroundStyle(.white)
                Spacer(minLength: 8)
                Capsule()
                    .fill(isOn.wrappedValue ? accent : Color.white.opacity(0.22))
                    .frame(width: 40, height: 24)
                    .overlay(alignment: isOn.wrappedValue ? .trailing : .leading) {
                        Circle().fill(.white).frame(width: 20, height: 20).padding(2)
                    }
            }
            .padding(.horizontal, 12)
            .frame(minHeight: 46)
            .contentShape(Rectangle())
        }
        .buttonStyle(DYPressButtonStyle(scale: 0.98))
        .accessibilityLabel(title)
        .accessibilityValue(isOn.wrappedValue ? "开" : "关")
        .accessibilityIdentifier(id)
    }

    private var qualityCard: some View {
        let cols = Array(repeating: GridItem(.flexible(), spacing: 6), count: 4)
        let current = model.quality ?? ""
        let options = [""] + model.qualityOptions
        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                Image(systemName: "sparkles.tv")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(.white.opacity(0.88))
                    .frame(width: 22, height: 22)
                Text("清晰度").font(.system(size: 15)).foregroundStyle(.white)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12).padding(.top, 12)
            LazyVGrid(columns: cols, spacing: 6) {
                ForEach(options, id: \.self) { opt in
                    let selected = opt == current
                    Button {
                        model.setQuality(opt.isEmpty ? nil : opt)
                        DYHaptics.selection()
                    } label: {
                        Text(opt.isEmpty ? "自动" : DYLiveModel.qualityName(opt))
                            .font(.system(size: 13, weight: selected ? .semibold : .regular))
                            .foregroundStyle(selected ? Color.black.opacity(0.86) : Color.white.opacity(0.88))
                            .lineLimit(1).minimumScaleFactor(0.8)
                            .frame(maxWidth: .infinity, minHeight: 38)
                            .background(Capsule().fill(selected ? Color.white : Color.white.opacity(0.10)))
                            .contentShape(Capsule())
                    }
                    .buttonStyle(DYPressButtonStyle(scale: 0.96))
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
            .padding(.horizontal, 12).padding(.bottom, 12)
        }
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(card))
        .accessibilityIdentifier("live.room.quality")
    }
}