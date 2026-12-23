# 拾云 Shiyun 1.4.0 正式版

三端同步更新：Android、iOS、Windows。

## 本版更新

- **TurboDL 引擎升级到 0.8.1**：
  - 三端统一使用 TurboDL 0.8.1 原生引擎（HTTP/1.1-3、FTP/SFTP、HLS/DASH、Metalink、磁力/BT）；
  - TurboCore v2 数据面、原生多分片事件循环、二进制断点日志与内存预算准入，高并发吞吐提升、峰值内存明显下降；
  - iOS 改为通过自维护 `KissMeml/TurboDL` fork 的 `native/engine/build-ios.sh` 原生产出 `CTurboDL.xcframework`（CMake 原生 iOS 静态库支持，不再运行时改写 CMake）；
- **iOS 功能对齐 Android（本版重点）**：
  - **转存到网盘**：解析结果里的文件可直接转存到自己的夸克、UC、百度、139、123、115、迅雷、光鸭网盘，支持浏览并选择目标目录；
  - **收藏 / 书签**：解析页可收藏链接与提取码，点击收藏项自动回填并重新解析，支持左滑删除；
  - **应用内媒体预览**：下载完成的视频使用原生 AVPlayer 播放、图片使用原生预览，其余类型继续回退 QuickLook；
  - **传输参数设置**：新增最大同时下载任务数、全局限速、失败自动重试次数与慢启动开关；
  - **目录浏览补齐**：个人网盘目录浏览新增蓝奏优享与小飞机网盘（含个人文件取链下载）；
- **下载并发与诊断（三端）**：
  - iOS 分网盘并发策略与 Android 对齐：自动按网盘安全上限、手动 16–512 线程、单盘覆盖与安全兜底开关；
  - iOS 隐藏连接数诊断入口（长按设置页版本号进入）；
  - Windows 端新增下载并发测速探针与连接数诊断工具；
- **构建与 CI**：
  - CI 的 TurboDL 源码统一改为 `KissMeml/TurboDL` 的 `main`；
  - iOS 缓存切换到 fork 的 per-slice 布局并使用新的 `turbodl-fork-ios-*` 缓存命名空间，清理旧缓存；
- 三端版本同步升级到 1.4.0（Android versionCode 50，iOS build 50）。

## 下载说明

- **Android**：`Shiyun-1.4.0-Android-arm64-v8a.apk`（arm64-v8a 单包，固定发布签名）
- **Windows 10/11 x64**：`Shiyun-1.4.0-Windows-x64-Setup.exe`（安装版）或 `Shiyun-1.4.0-Windows-x64-portable.zip`（便携版）
- **iOS 15+**：`Shiyun-1.4.0-iOS-unsigned.ipa`（未签名 IPA，使用自己的 Apple ID / 个人证书签名安装）
