import CoreGraphics
import Foundation

/// 铺满宽度。默认关闭：视频和屏幕同向时也先完整显示，避免默认裁掉画面；
/// 用户手动开启后，同向且裁切不超过 6% 才 Aspect Fill，异向保持 Aspect Fit。
/// 播放容器始终铺满屏幕；关掉铺满后，内容缩小，四周露出已有的环境光。
enum DYVideoFit {
    static let preferenceKey = "douyin_autofit_v1"
    static let title = "铺满宽度"
    static let moreIdentifier = "douyin.quick.fit"
    /// 默认关闭铺满，不裁切画面；只有用户明确开启后才按同向且裁切 ≤ 6% 铺满。
    static let defaultFillWidth = false
    /// 松手后临时捏合缩放必须回到 1，模式只由 fillWidth 决定。
    static let releasedScale: CGFloat = 1
    static let pinchFitBelow: CGFloat = 0.94
    static let pinchFillAbove: CGFloat = 1.06

    enum Surface: Equatable {
        /// 默认 / 简洁 / 极简，以及从作者、搜索、消息点开的列表播放器。
        case upstreamMore
        /// 经典模式顶栏「更多」。
        case classicMore
        /// 经典模式长按打开的视频设置。
        case classicOptions
        /// 全局设置页不重复放播放页开关。
        case settings
    }

    enum Presentation: Equatable {
        case aspectFill
        case aspectFit
    }

    static func showsLabeledControl(on surface: Surface) -> Bool {
        switch surface {
        // 默认/简洁/极简按钮栏的全屏（铺满）键已换成转发，铺满收进「更多」；经典照旧
        case .classicMore, .classicOptions, .upstreamMore: true
        case .settings: false
        }
    }

    /// 经典、概念走顶栏更多；其余界面模式走播放页更多（本文件单独参与脚本测试，不引用 DDChromeMode）。
    static func moreSurface(for chromeMode: String) -> Surface {
        chromeMode == "duoClassic" || chromeMode == "concept" ? .classicMore : .upstreamMore
    }

    static func storedFillWidth(in defaults: UserDefaults) -> Bool {
        guard defaults.object(forKey: preferenceKey) != nil else { return defaultFillWidth }
        return defaults.bool(forKey: preferenceKey)
    }

    static func setFillWidth(_ fill: Bool, in defaults: UserDefaults) {
        defaults.set(fill, forKey: preferenceKey)
    }

    /// 捏合收拢提交完整画面，捏开展开提交铺满。死区内返回 nil，不改偏好。
    static func pinchCommit(magnitude: CGFloat) -> Bool? {
        if magnitude < pinchFitBelow { return false }
        if magnitude > pinchFillAbove { return true }
        return nil
    }

    /// 只有正常结束的捏合才通知页面。取消或失败不写偏好。
    static func applyPinchEnd(magnitude: CGFloat, endedNormally: Bool, notify: ((Bool) -> Void)?) {
        guard endedNormally, let fill = pinchCommit(magnitude: magnitude) else { return }
        notify?(fill)
    }

    static func sameOrientation(videoAspect: Double, screenAspect: Double) -> Bool {
        (videoAspect < 1) == (screenAspect < 1)
    }

    /// 同方向铺满时最多允许多少画面被裁掉：超过就改成完整显示（两侧/上下由模糊背景补齐），避免显示不完整。
    static let maxCropFraction: Double = 0.06

    static func cropFraction(videoAspect: Double, screenAspect: Double) -> Double {
        guard videoAspect > 0, screenAspect > 0 else { return 0 }
        let hi = max(videoAspect, screenAspect), lo = min(videoAspect, screenAspect)
        return Double((hi - lo) / hi)
    }

    static func presentation(fillWidth: Bool, videoAspect: Double, screenAspect: Double) -> Presentation {
        guard fillWidth, sameOrientation(videoAspect: videoAspect, screenAspect: screenAspect) else { return .aspectFit }
        return cropFraction(videoAspect: videoAspect, screenAspect: screenAspect) <= maxCropFraction ? .aspectFill : .aspectFit
    }

    /// 全屏容器不变。Fit 时返回居中内容尺寸，短边留给环境光。
    static func contentSize(container: CGSize, videoAspect: Double, fillWidth: Bool) -> CGSize {
        guard container.width > 1, container.height > 1 else { return container }
        let screenAspect = container.width / container.height
        let aspect = videoAspect > 0 ? videoAspect : screenAspect
        guard presentation(fillWidth: fillWidth, videoAspect: aspect, screenAspect: screenAspect) == .aspectFit else {
            return container
        }
        if aspect > screenAspect {
            return CGSize(width: container.width, height: container.width / aspect)
        }
        return CGSize(width: container.height * aspect, height: container.height)
    }

    /// 完整画面（Fit）时上下留边：画面上沿的留边占总留边的比例。0.5 是正中，小于 0.5 偏上。
    static let fitTopGapRatio: CGFloat = 0.38

    /// 竖屏直板机上，Fit 画面（横屏视频、关掉铺满的竖视频）不放正中而是偏上，视觉重心和抖音一致。
    /// 返回需要额外加的 y 偏移（向上为负）；铺满、横屏窗口、Duo 的合屏/半折窗格不偏移。
    static func fitVerticalBias(viewport: CGSize, fitted: CGSize, isDuo: Bool) -> CGFloat {
        guard !isDuo, viewport.height > viewport.width, fitted.width > 0, fitted.height > 0 else { return 0 }
        let slack = viewport.height - fitted.height
        guard slack > 2 else { return 0 }
        return slack * (fitTopGapRatio - 0.5)
    }

    /// Keep the pager and player at their original size while moving the rendered image.
    static func commentPlacement(viewport: CGRect, fitted: CGSize, target: CGRect?) -> (scale: CGFloat, offset: CGSize) {
        guard let target, fitted.width > 0, fitted.height > 0 else { return (1, .zero) }
        let scale = min(1, target.width / fitted.width, target.height / fitted.height)
        let centerY = target.minY + fitted.height * scale / 2
        return (scale, CGSize(width: target.midX - viewport.midX, height: centerY - viewport.midY))
    }

    /// VLC 先按等比 fit 画，再只在需要铺满时放大。Fit 的倍数是 1。
    static func vlcScale(fillWidth: Bool, videoAspect: Double, screenAspect: Double) -> CGFloat {
        guard videoAspect > 0, screenAspect > 0 else { return 1 }
        guard presentation(fillWidth: fillWidth, videoAspect: videoAspect, screenAspect: screenAspect) == .aspectFill else { return 1 }
        return CGFloat(max(screenAspect / videoAspect, videoAspect / screenAspect))
    }

    /// 推荐流按横屏还是竖屏选片：半折叠时横竖反过来。
    /// 竖拿半折（视频在上半块，是横的）→ 横屏；横拿半折（视频在左半块，是竖的）→ 竖屏；没半折看窗口宽高。
    static func feedPlaysLandscape(window: CGSize, halfFolded: Bool) -> Bool {
        let landscapeWindow = window.width > window.height
        return halfFolded ? !landscapeWindow : landscapeWindow
    }
}
