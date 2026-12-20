import SwiftUI

/// 聊天页顶栏的头像胶囊：头像 + 昵称（+ 聊天火花 + 箭头），点开好友主页。
/// 放在导航栏右上角「···」按钮左边（见 DouyinMessages 的 ToolbarItemGroup），不再浮在消息上方挡住聊天内容。
struct DYChatHeader: View {
    let row: DYConversationRow
    var maximumWidth: CGFloat = 190
    let onProfile: (() -> Void)?

    var body: some View {
        Group {
            if let onProfile {
                Button(action: onProfile) { label }.buttonStyle(.plain)
                    .accessibilityLabel("\(displayName)，好友主页")
            } else {
                label.accessibilityElement(children: .combine)
            }
        }
        .frame(maxWidth: maximumWidth, alignment: .trailing)
        .fixedSize(horizontal: true, vertical: true)
        .ddGlassEffect(onProfile == nil ? .regular : .regular.interactive(), in: .capsule)
        .accessibilityIdentifier("douyin.messages.chat.header")
    }

    private var displayName: String {
        let name = row.name.trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty ? "聊天" : name
    }

    private var label: some View {
        HStack(spacing: 6) {
            CachedAsyncImage(url: row.avatar.flatMap(URL.init(string:))) { image in
                image.resizable().scaledToFill()
            } placeholder: {
                Image(systemName: "person.crop.circle.fill").resizable().scaledToFit()
                    .foregroundStyle(Color.ddSecondaryLabel)
            }
            .frame(width: 30, height: 30).clipShape(.circle)
            .accessibilityHidden(true)
            Text(displayName)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.primary)
                .lineLimit(1)
                .truncationMode(.tail)
                .frame(maxWidth: 112, alignment: .leading)
            if let streak = row.streak { DYStreakBadge(streak: streak) }
            if onProfile != nil {
                Image(systemName: "chevron.forward").font(.caption2.weight(.semibold)).foregroundStyle(Color.ddSecondaryLabel)
            }
        }
        .padding(.leading, 5).padding(.trailing, 10).padding(.vertical, 5)
        .contentShape(.capsule)
    }
}
