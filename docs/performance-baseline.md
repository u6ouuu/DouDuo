# 性能基线方案（Instruments）

说明：当前开发环境是 Linux 容器，没有 Xcode / Instruments / iOS 真机，因此这里只准备工作清单与观测点，实际基线需要在 macOS + Xcode 27 + iPhone 上采集。采集前先安装 v11 待签名 IPA，并记录设备型号 / iOS 版本 / 是否开启省电帧率 / 外观模式。

## 采集前固定条件

- 同一台手机、同一套网络（建议 Wi‑Fi 与 5G 各测一次）、亮度与省电模式固定。
- App 冷启动后等首条视频稳定播放 10 秒再开始计时；每次测试前杀掉进程。
- 测试数据固定：同一推荐流顺序刷 10 条（含至少 3 条竖屏全屏视频、3 条横屏/留白视频、1 条长文案、1 条带图集）。
- v11 重点观察：推荐页滑动、文案自动展开、视频页横屏进入 / 退出、评论输入栏、作者主页展开简介。

## Instruments 模板与指标

### 1. Time Profiler（主线程 CPU）

- 操作：冷启动 → 推荐流连续上滑 10 条 → 打开评论 → 输入 1 条评论并发送 → 返回 → 进作者主页再返回。
- 记录：主线程 Call Tree（隐藏 System Libraries，展开 `DouDuo` 符号）；重点看
  - `DYFeedPager` body / `DYUpstreamVideoPage.body` 单帧耗时；
  - `CachedAsyncImage` 解码与 SwiftUI 布局；
  - `DYAdaptiveCaption.measure` / `onGeometryChange` 是否重复布局。
- 目标基线：主线程最重调用栈 < 8 ms；滑动期间 120Hz 掉落帧数作为对比基线；先记录 v11 数值，不做无依据的「100 倍」承诺。

### 2. Core Animation / Hitches

- 记录：FPS、Hitch Time Ratio、Long View Body Updates。
- 操作：快速连滑 20 条；长按屏幕两侧 2 倍速区域边缘和内区各 5 次；双击点赞；展开 / 收起长文案。
- 重点：`DYUpstreamVideoPage` 的 `@StateObject` 变化、`videoLandscape.active` 切换不应导致整页重绘超过 1 次/操作。

### 3. Allocations + Leaks

- 操作：进入 / 退出视频页横屏 5 次、打开 / 关闭作者主页 5 次、评论面板打开 / 关闭 5 次、退出推荐页。
- 记录：Persistent Bytes 是否随操作线性增长、Leaks 中是否有 `DYVideoLandscape` / `AVPlayer` / `UIHostingController` 环。
- 目标：循环 5 次后退出，Persistent Bytes 回落到 ±10% 基线内；无新增泄漏对象。

### 4. Network（可选）

- 操作：刷 10 条视频，记录首帧时间与预缓存命中。
- 目标：第 2–10 条首帧 P50 / P90 作为基线，验证预缓存不阻塞主线程。

### 5. 真机日志

- 过滤 `DDVIDEO_ROTATE`、`DDORIENT`、`DDLIVE_ROTATE`、`DDFORWARD`。
- 横屏进入 / 退出应各出现一次 `DDVIDEO_ROTATE mask=...`，无连续重复旋转；卡死时导出 `sample` 或 sysdiagnose 定位主线程阻塞点。

## 输出格式

将每次采集结果写入下表（同一个版本至少 3 次取中位数）：

| 场景 | 指标 | 基线值 | 目标 |
| --- | --- | --- | --- |
| 冷启动 → 首条稳定播放 | 耗时 ms | 待测 | 不超过基线 |
| 推荐流连滑 20 条 | Hitch Time Ratio / 掉帧 | 待测 | 较基线下降 |
| 打开评论 → 发送 | 主线程峰值 / 耗时 | 待测 | 不超过基线 |
| 横屏进入 / 退出 | 转屏耗时 / 卡顿 | 待测 | 1 秒内完成、无卡死 |
| 作者主页展开简介 | 布局耗时 | 待测 | 视频网格平滑下移 |

> 采集完成后把 Instruments `.trace` 导出文件名、设备与日期补充到本文件；后续性能优化以此表作为回归基线。