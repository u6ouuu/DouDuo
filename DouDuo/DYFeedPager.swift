import SwiftUI

/// 全屏菜单打开时锁住外层竖向翻页：菜单内滚动 / 遮罩上拖拽只归菜单处理，不再把视频翻到下一条。
final class DYFullscreenMenuState: ObservableObject {
    static let shared = DYFullscreenMenuState()
    @Published var blocksPaging = false
    /// 直播间更多菜单 / 消息区滚动时锁住直播间的上下换台，避免滑动穿透导致菜单闪烁或整页复位。
    @Published var blocksLivePaging = false
    /// 直播消息区正在滑动 / 触摸时也锁住换台，让消息列表自己滚，不会把整间直播间滑走。
    @Published var blocksLiveChatPaging = false
    private init() {}
}

struct DYFeedPager<Page: View>: View {
    let items: [DYAweme]
    @Binding var currentID: String?
    @Binding var scrollID: String?
    var pageAxes: Axis.Set = .vertical
    /// 第二个参数 = 这一条是不是当前条，用分页器自己读到的 currentID 算。
    @ViewBuilder let page: (DYAweme, Bool) -> Page

    @State private var mounted: [String] = []
    @State private var shiftTask: Task<Void, Never>?
    @State private var jumpToken = 0
    @State private var scrollMoving = false
    @State private var userScrolling = false
    @State private var scrollEndTask: Task<Void, Never>?
    @State private var hideTask: Task<Void, Never>?
    @ObservedObject private var fullscreenMenu = DYFullscreenMenuState.shared
    static var shiftDelay: TimeInterval { 0.3 }

    var body: some View {
        GeometryReader { geo in
            let h = max(geo.size.height, 1)
            ScrollView(.vertical) {
                ZStack(alignment: .top) {
                    Color.clear.frame(width: geo.size.width, height: h * CGFloat(max(items.count, 1)))
                    ForEach(slots, id: \.item.id) { slot in
                        Group {
                            if slot.mounted {
                                page(slot.item, slot.item.id == currentID)
                            } else {
                                DYPagerPlaceholder(item: slot.item, showsCover: true)
                            }
                        }
                        .frame(width: geo.size.width, height: h)
                        .clipped()
                        .opacity(slot.item.id == currentID || scrollMoving || userScrolling ? 1 : 0)
                        .offset(y: CGFloat(slot.index) * h)
                        .id(slot.item.id)
                    }
                }
                .frame(width: geo.size.width, height: h * CGFloat(max(items.count, 1)), alignment: .top)
                .background(DYPagingSpeedBridge(ids: items.map(\.id), currentID: $currentID, jumpToken: jumpToken))
            }
            .dyOnScrollPhaseChange { _, phase in
                hideTask?.cancel()
                if phase != .idle {
                    if !scrollMoving { scrollMoving = true }
                } else {
                    hideTask = Task { @MainActor in
                        try? await Task.sleep(nanoseconds: 300_000_000)
                        guard !Task.isCancelled else { return }
                        scrollMoving = false
                    }
                }
            }
            .scrollTargetBehavior(.paging)
            .scrollIndicators(.hidden)
            .scrollBounceBehavior(.always)
            .scrollDisabled(fullscreenMenu.blocksPaging || fullscreenMenu.blocksLivePaging || fullscreenMenu.blocksLiveChatPaging)
            .ignoresSafeArea()
        }
        .background(Color.black.ignoresSafeArea())
        .ignoresSafeArea()
        .simultaneousGesture(DragGesture(minimumDistance: 8)
            .onChanged { value in
                guard abs(value.translation.height) > abs(value.translation.width) else { return }
                scrollEndTask?.cancel()
                if !userScrolling { userScrolling = true }
                if #available(iOS 18.0, *) {
                    // onScrollPhaseChange 已接管 scrollMoving
                } else {
                    // iOS 17 兜底：手指在拖就当作正在翻页，非当前页保持可见
                    hideTask?.cancel()
                    if !scrollMoving { scrollMoving = true }
                }
            }
            .onEnded { _ in
                scrollEndTask = Task {
                    try? await Task.sleep(nanoseconds: 800_000_000)
                    guard !Task.isCancelled else { return }
                    userScrolling = false
                }
                if #available(iOS 18.0, *) {
                    // onScrollPhaseChange 已接管 scrollMoving
                } else {
                    hideTask?.cancel()
                    hideTask = Task { @MainActor in
                        try? await Task.sleep(nanoseconds: 300_000_000)
                        guard !Task.isCancelled else { return }
                        scrollMoving = false
                    }
                }
            })
        .onAppear {
            scrollID = currentID
            if let id = currentID { DDAudioFloor.commit(id, via: "appear") }
            mounted = window(around: currentID)
            jumpToken &+= 1
        }
        .onChange(of: currentID) { _, id in
            if let id { DDAudioFloor.commit(id, via: "current") }
            if let id, !mounted.contains(id) { mounted.append(id) }
            scheduleShift()
            jumpToken &+= 1
        }
        .onChange(of: items.map(\.id)) { _, _ in
            if let id = currentID, !mounted.contains(id) { mounted.append(id) }
            scheduleShift()
            jumpToken &+= 1
        }
        .onChange(of: scrollID) { _, id in
            guard let id, id == currentID else { return }
            jumpToken &+= 1
        }
    }

    private struct Slot { let item: DYAweme; let index: Int; let mounted: Bool }

    private var slots: [Slot] {
        guard let id = currentID, let i = items.firstIndex(where: { $0.id == id }) else {
            return items.prefix(2).enumerated().map { Slot(item: $1, index: $0, mounted: mounted.contains($1.id)) }
        }
        let lo = max(0, i - 2), hi = min(items.count - 1, i + 2)
        guard lo <= hi else { return [] }
        return (lo...hi).map { k in
            let it = items[k]
            return Slot(item: it, index: k, mounted: k == i || mounted.contains(it.id))
        }
    }

    private func window(around id: String?) -> [String] {
        guard let id, let i = items.firstIndex(where: { $0.id == id }) else { return items.prefix(2).map(\.id) }
        return items[max(0, i - 1)...min(items.count - 1, i + 1)].map(\.id)
    }

    private func scheduleShift() {
        shiftTask?.cancel()
        shiftTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: UInt64(Self.shiftDelay * 1_000_000_000))
            guard !Task.isCancelled else { return }
            let next = window(around: currentID)
            if next != mounted { mounted = next }
        }
    }
}
