import SwiftUI
import UIKit

/// 直播间「横屏观看」：真旋转窗口，不是把画面 rotationEffect 假转 90°。
///
/// 为什么不假转：假转只转画面，状态栏、键盘、弹窗、安全区全都留在竖屏坐标系里，
/// 弹幕和输入框一碰键盘就错位，退出时还得反向补一次；系统级旋转由 UIKit 统一处理这些。
///
/// 方向锁定的出口只有一个：`DouDuoAppDelegate.application(_:supportedInterfaceOrientationsFor:)`
/// 读这里的 `lock`。它不是全局开关，谁打开谁负责关——离开直播间必须 `followSystem()`，
/// 否则整个 App 会被留在横屏，推荐页也会横着显示。
@MainActor
final class DYLiveOrientation: ObservableObject {
    static let shared = DYLiveOrientation()

    /// AppDelegate 在非隔离回调里读它，所以标 nonisolated(unsafe)。
    /// 只有本类型（全部入口都在主线程）会写。
    private(set) nonisolated(unsafe) static var lock: UIInterfaceOrientationMask?

    /// 给按钮用的镜像状态。系统的旋转回调不会回头通知 SwiftUI，所以这里自己记。
    @Published private(set) var landscape = false
    /// 最近一次主动转屏 / 系统转屏的时间：用来区分「转屏导致的视图重建」和「用户真的离开直播」
    private(set) var lastChangeAt = Date.distantPast
    private var rotationObserver: NSObjectProtocol?

    private init() {
        UIDevice.current.beginGeneratingDeviceOrientationNotifications()
        rotationObserver = NotificationCenter.default.addObserver(
            forName: UIDevice.orientationDidChangeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.lastChangeAt = Date() }
        }
    }

    /// 进横屏并锁住
    func enter() { apply(.landscape) }
    /// 回竖屏并锁住（松手后不会又跟着设备转回去）
    func exit() { apply(.portrait) }
    /// 交还系统（离开直播间时调用）
    func followSystem() { apply(nil) }

    func toggle() { landscape ? exit() : enter() }

    /// 按「界面实际朝向」切换，而不是只看方向锁：
    /// 用户自己把手机横过来时锁是空的，但界面已经是横的，这时点按钮应该是回竖屏。
    func switchFrom(_ currentlyLandscape: Bool) {
        currentlyLandscape ? exit() : enter()
    }

    private func apply(_ mask: UIInterfaceOrientationMask?) {
        Self.lock = mask
        lastChangeAt = Date()
        landscape = (mask == UIInterfaceOrientationMask.landscape)
        guard let scene = Self.keyScene else { return }
        // 交还系统时先看「更多」里的方向锁，没锁再按机型给默认集合：iPad 保留倒置竖屏，和 Info.plist 一致
        let target = mask ?? DYOrientationLock.current.mask ?? DYOrientationLock.systemDefault
        // 顺序不能反：先让系统重新询问 supportedInterfaceOrientations，
        // 再请求几何更新。先请求的话会被判成「本页面不允许这个方向」而原地不动。
        scene.keyWindow?.rootViewController?.setNeedsUpdateOfSupportedInterfaceOrientations()
        scene.requestGeometryUpdate(.iOS(interfaceOrientations: target)) { error in
            DYLiveModel.log("DDLIVE_ROTATE fail \(error.localizedDescription)")
        }
        DYLiveModel.log("DDLIVE_ROTATE mask=\(mask.map { String($0.rawValue) } ?? "system")")
    }

    /// 前台活跃的那个 scene；找不到就退到第一个连接的。
    static var keyScene: UIWindowScene? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        return scenes.first { $0.activationState == .foregroundActive } ?? scenes.first
    }
}

/// 视频页独立的「横屏观看」：只把当前视频切成全屏横屏观看，左上角一颗「退出横屏」。
/// 不落盘，离开视频页 / 退出全屏即恢复竖屏；与设置里的「全局横屏」互不混淆。
@MainActor
final class DYVideoLandscape: ObservableObject {
    static let shared = DYVideoLandscape()

    private(set) nonisolated(unsafe) static var lock: UIInterfaceOrientationMask?
    @Published private(set) var active = false
    /// 由设备旋转自动进入的全屏：转回竖屏时自动退出；手动点全屏不跟随设备旋转。
    private(set) var enteredByRotation = false
    private(set) var lastChangeAt = Date.distantPast
    private var exitTask: DispatchWorkItem?

    private init() {}

    func enter(byRotation: Bool = false) {
        guard !active else { return }
        // 全局横屏已经锁着时，整个 App 本来就是横的：直接进入全屏观看状态，不再重复转屏
        active = true
        enteredByRotation = byRotation
        lastChangeAt = Date()
        exitTask?.cancel()
        if DYOrientationLock.current == .landscape || DYLiveOrientation.lock == .landscape { return }
        Self.lock = .landscape
        apply(.landscape)
    }

    func exit() {
        guard active || Self.lock != nil else { return }
        active = false
        enteredByRotation = false
        lastChangeAt = Date()
        exitTask?.cancel()
        guard DYLiveOrientation.lock == nil else { Self.lock = nil; return }
        if DYOrientationLock.current == .landscape { Self.lock = nil; return }
        Self.lock = nil
        apply(.portrait)
    }

    /// 设备转回竖屏：只有「因旋转自动进入」的全屏才自动退出；手动点的全屏保持。
    func exitIfEnteredByRotation() {
        guard active, enteredByRotation else { return }
        DYLiveModel.log("DDVIDEO_ROTATE auto-exit-portrait")
        exit()
    }

    /// 离开推荐页 / 强制清理时调用（不弹提示）
    func reset() {
        exitTask?.cancel()
        guard active || Self.lock != nil else { return }
        active = false
        enteredByRotation = false
        Self.lock = nil
        if DYLiveOrientation.lock == nil, DYOrientationLock.current != .landscape {
            apply(.portrait)
        }
    }

    private func apply(_ mask: UIInterfaceOrientationMask) {
        guard let scene = DYLiveOrientation.keyScene else { return }
        // 延后一拍：避免在按钮事务 / 长按菜单收起的同时同步转屏
        DispatchQueue.main.async {
            scene.keyWindow?.rootViewController?.setNeedsUpdateOfSupportedInterfaceOrientations()
            scene.requestGeometryUpdate(.iOS(interfaceOrientations: mask)) { error in
                DYLiveModel.log("DDVIDEO_ROTATE fail \(error.localizedDescription)")
            }
            DYLiveModel.log("DDVIDEO_ROTATE mask=\(mask.rawValue)")
        }
    }
}

/// 全局横屏：整个 App 界面固定横屏，入口在「设置 → 界面与播放」。
/// 记在本机，下次打开照旧。与视频页单独的「横屏观看」（DYVideoLandscape）区分：
/// 全局横屏会连设置 / 消息 / 我的一起横过来；「横屏观看」只把当前视频切成全屏横屏，左上角可退出。
/// 直播间自己的横竖屏按钮（DYLiveOrientation.lock）优先；离开直播间交还系统时回到这里的设定。
enum DYOrientationLock: String, CaseIterable, Identifiable {
    case auto, landscape
    static let key = "douyin_orientation_lock_v1"
    static let moreIdentifier = "douyin.quick.orientation"
    var id: String { rawValue }

    nonisolated static var current: Self {
        Self(rawValue: UserDefaults.standard.string(forKey: key) ?? "") ?? .auto
    }
    /// 不锁时的方向集合：与 Info.plist 一致（iPhone 竖屏 + 左右横屏，iPad 全部）
    nonisolated static var systemDefault: UIInterfaceOrientationMask {
        UIDevice.current.userInterfaceIdiom == .pad ? .all : .allButUpsideDown
    }
    nonisolated var mask: UIInterfaceOrientationMask? {
        switch self { case .auto: nil; case .landscape: .landscape }
    }
    /// 「更多」里点一下：自动 ⇄ 锁横屏
    var next: Self { self == .auto ? .landscape : .auto }
    /// 提示语（切换后弹出）
    var title: String {
        switch self { case .auto: "已关闭全局横屏"; case .landscape: "已开启全局横屏" }
    }
    /// 设置里的开关文案
    var shortTitle: String { "全局横屏" }
    var icon: String {
        switch self { case .auto: "rectangle.landscape.rotate"; case .landscape: "rectangle.landscape.rotate" }
    }

    /// 存下并立即转过去，弹一句提示
    @MainActor static func set(_ value: Self) {
        UserDefaults.standard.set(value.rawValue, forKey: key)
        DYActionHUD.show(value.title, icon: value.icon)
        DYLiveModel.log("DDORIENT lock=\(value.rawValue)")
        // 稍等开关 / 设置页动画走完再转屏：避免在 SwiftUI 事务中同步改方向导致卡死
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { apply() }
    }

    /// 让系统重新询问支持的方向，再按设定请求旋转。直播间锁着方向时由直播间说了算，这里不动。
    @MainActor static func apply() {
        guard DYLiveOrientation.lock == nil, DYVideoLandscape.lock == nil, let scene = DYLiveOrientation.keyScene else { return }
        scene.keyWindow?.rootViewController?.setNeedsUpdateOfSupportedInterfaceOrientations()
        // 解锁时转回手机实际朝向（锁横屏时竖着拿，解锁就该回竖屏，不能停在横屏等下一次转动）
        let target = current.mask ?? physicalMask ?? systemDefault
        scene.requestGeometryUpdate(.iOS(interfaceOrientations: target)) { error in
            DYLiveModel.log("DDORIENT fail \(error.localizedDescription)")
        }
    }

    /// 手机此刻的物理朝向；平放 / 未知时返回 nil
    @MainActor private static var physicalMask: UIInterfaceOrientationMask? {
        let d = UIDevice.current
        if !d.isGeneratingDeviceOrientationNotifications { d.beginGeneratingDeviceOrientationNotifications() }
        switch d.orientation {
        case .portrait: return .portrait
        case .landscapeLeft: return .landscapeRight   // 设备朝向与界面朝向左右相反
        case .landscapeRight: return .landscapeLeft
        default: return nil
        }
    }
}



/// 直播间画面右侧居中贴边的横屏 / 竖屏切换。
/// 按钮本身不决定位置，由直播页按 video 矩形的右边缘和垂直中点摆放，
/// 这样折叠分屏、横竖屏切换后都跟着画面走，不会和顶部主播栏、底部输入框抢位置。
struct DYLiveLandscapeButton: View {
    let tint: Color

    @StateObject private var orientation = DYLiveOrientation.shared

    /// 界面实际是不是横的：自己把手机横过来时方向锁是空的，但界面已经横了。
    /// 系统旋转不会通知 SwiftUI，所以在 body 求值时读一次——页面几何一变就会重算，
    /// 读数不会一直陈旧。
    private var isLandscape: Bool {
        orientation.landscape || (Self.sceneOrientation?.isLandscape ?? false)
    }

    private static var sceneOrientation: UIInterfaceOrientation? {
        UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
            .first { $0.activationState == .foregroundActive }?.interfaceOrientation
    }

    var body: some View {
        Button {
            withAnimation(.easeInOut(duration: 0.2)) { orientation.switchFrom(isLandscape) }
        } label: {
            Image(systemName: isLandscape ? "rectangle.portrait.arrowtriangle.2.inward"
                                          : "rectangle.landscape.rotate")
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(tint)
                .frame(width: 34, height: 34)
                .background(Circle().fill(.black.opacity(0.28)))
                .frame(width: 40, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isLandscape ? "退出横屏" : "横屏观看")
        .accessibilityIdentifier("live.room.landscape")
    }
}
