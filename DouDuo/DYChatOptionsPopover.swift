import SwiftUI
import WebKit

/// Reads the currently available official controls rather than inventing a menu.
struct DYChatOptionsPopover: View {
    let web: WKWebView
    let conversationID: String
    let onChange: () -> Void
    @Environment(\.dismiss) private var dismiss
    @Environment(\.appTheme) private var theme
    @Environment(\.colorScheme) private var scheme
    @State private var options: [DYChatOption] = []
    @State private var loading = true
    @State private var working: String?
    @State private var error: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("聊天设置")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Color.ddSecondaryLabel)
                .padding(.horizontal, 14).padding(.top, 10).padding(.bottom, 4)
            if loading {
                HStack(spacing: 8) {
                    ProgressView().controlSize(.small)
                    Text("正在读取设置…")
                        .font(.system(size: 13))
                        .foregroundStyle(Color.ddSecondaryLabel)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 14).padding(.vertical, 14)
            } else {
                ScrollView {
                    VStack(spacing: 0) {
                        ForEach(options) { option in
                            Button { Task { await perform(option) } } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: symbol(for: option.title))
                                        .font(.system(size: 14, weight: .medium)).foregroundStyle(Color.ddSecondaryLabel).frame(width: 18)
                                    Text(option.title)
                                        .font(.system(size: 14))
                                        .multilineTextAlignment(.leading)
                                    Spacer(minLength: 16)
                                    if working == option.id {
                                        ProgressView()
                                    } else if let checked = option.checked {
                                        Image(systemName: checked ? "checkmark.circle.fill" : "circle")
                                            .foregroundStyle(checked ? theme.accent.color(for: scheme) : Color.ddSecondaryLabel)
                                    } else {
                                        Image(systemName: "chevron.forward").font(.caption).foregroundStyle(Color.ddSecondaryLabel)
                                    }
                                }
                                .frame(minHeight: 42)
                                .padding(.horizontal, 14).padding(.vertical, 1)
                                .contentShape(.rect)
                            }
                            .buttonStyle(DYPressButtonStyle(scale: 0.98))
                            .disabled(working != nil || option.disabled)
                            .accessibilityValue(option.checked.map { $0 ? "已开启" : "已关闭" } ?? "")
                        }
                        if let error {
                            Text(error).font(.footnote).foregroundStyle(Color.ddSecondaryLabel).padding(.horizontal, 14).padding(.top, 10)
                            Button("重试") { Task { await reload() } }
                                .font(.footnote.weight(.semibold))
                                .frame(minHeight: 44)
                                .padding(.horizontal, 14).padding(.bottom, 6)
                        }
                    }
                }
                .frame(maxHeight: 360)
                .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(width: 236)
        .padding(.bottom, 8)
        .tint(theme.accent.color(for: scheme))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("douyin.messages.options")
        .task { await reload() }
    }

    private func symbol(for title: String) -> String {
        if title.contains("免打扰") { return "bell.slash" }
        if title.contains("置顶") { return "pin" }
        if title.contains("举报") { return "flag" }
        if title.contains("退出") { return "rectangle.portrait.and.arrow.right" }
        return "ellipsis.circle"
    }

    private var nativeID: String? {
        guard DYNativeSwitch.conversationSetting.on, conversationID.hasPrefix("conversation:") else { return nil }
        return String(conversationID.dropFirst("conversation:".count))
    }

    private func reload() async {
        loading = true
        error = nil
        defer { loading = false }
        // 原生：置顶 / 免打扰直接读会话设置（不到 1 秒）；网页里其余选项随后补上
        if let id = nativeID {
            do {
                let c = try await DYNativeIM.shared.freshConversation(id)
                let native = [DYChatOption(id: "native:pin", title: "置顶聊天", checked: c.pinned, disabled: false),
                              DYChatOption(id: "native:mute", title: "消息免打扰", checked: c.muted, disabled: false)]
                options = native
                loading = false
                DYLiveModel.log("DDCHATOPT native pin=\(c.pinned) mute=\(c.muted)")
                if let rest = try? await DYChatWebBridge.options(web, id: conversationID) {
                    let skip = ["置顶", "免打扰"]
                    options = native + rest.filter { o in !skip.contains { o.title.contains($0) } }
                }
                return
            } catch {
                DYLiveModel.log("DDCHATOPT native fail \(error) fallback=web")
            }
        }
        do {
            options = try await DYChatWebBridge.options(web, id: conversationID)
            if options.isEmpty { error = "暂时无法读取聊天设置，请重试。" }
        } catch {
            self.error = "暂时无法读取聊天设置，请重试。"
        }
    }

    private func perform(_ option: DYChatOption) async {
        guard working == nil else { return }
        working = option.id
        defer { working = nil }
        do {
            if option.id.hasPrefix("native:"), let id = nativeID {
                let next = !(option.checked ?? false)
                try await DYNativeIM.shared.setConversationSetting(id, pin: option.id == "native:pin" ? next : nil,
                                                                   mute: option.id == "native:mute" ? next : nil)
                if let i = options.firstIndex(where: { $0.id == option.id }) {
                    options[i] = DYChatOption(id: option.id, title: option.title, checked: next, disabled: false)
                }
                onChange()
                return
            }
            try await DYChatWebBridge.performOption(option, web: web, id: conversationID)
            onChange()
            if option.checked == nil { dismiss() } else { await reload() }
        } catch {
            self.error = "操作未完成，请稍后重试。"
        }
    }
}
