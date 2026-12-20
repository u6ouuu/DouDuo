#if DEBUG
import SwiftUI

/// Direct, silent launch of the real message UI; fixtures use an isolated cache.
struct DYMessageLayoutProbe: View {
    @AppStorage(DDChromeMode.key) private var mode = DDChromeMode.classic.rawValue
    @State private var tab = DYMainTab.messages
    @Environment(\.appTheme) private var theme
    @Environment(\.colorScheme) private var scheme
    private let bridge = DouyinBridge()

    var body: some View {
        Group {
            if DDChromeMode.isClassic(mode) {
                classicTabs
            } else {
                DYMessagesScreen(bridge: bridge, onClose: {}, onMine: {}, onWeb: { _ in })
            }
        }
        .overlay(alignment: .bottom) {
            if ProcessInfo.processInfo.environment["DOUDUO_HIDE_FIXTURE"] == "1" {
                Button("模拟新消息") {
                    Task { _ = try? await DYMessageCache.shared.chatModel.web?.evaluateJavaScript("people[0].text = '新的离线消息'; renderRows();") }
                }
                .accessibilityIdentifier("fixture.receive")
            }
        }
    }

    @ViewBuilder
    private var classicTabs: some View {
        if #available(iOS 18.0, *) {
            TabView(selection: $tab) {
                Tab("我的", systemImage: "person.crop.circle", value: DYMainTab.mine) { Text("我的") }
                Tab("消息", systemImage: "bubble.left.and.bubble.right", value: DYMainTab.messages) {
                    DYMessagesScreen(bridge: bridge, onWeb: { _ in })
                }
                Tab("首页", systemImage: "house", value: DYMainTab.home) { Text("首页") }
            }
            .tint(theme.accent.color(for: scheme))
        } else {
            TabView(selection: $tab) {
                Text("我的")
                    .tabItem { Label("我的", systemImage: "person.crop.circle") }
                    .tag(DYMainTab.mine)
                DYMessagesScreen(bridge: bridge, onWeb: { _ in })
                    .tabItem { Label("消息", systemImage: "bubble.left.and.bubble.right") }
                    .tag(DYMainTab.messages)
                Text("首页")
                    .tabItem { Label("首页", systemImage: "house") }
                    .tag(DYMainTab.home)
            }
            .tint(theme.accent.color(for: scheme))
        }
    }
}
#endif
