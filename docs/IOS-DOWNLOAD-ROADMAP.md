# iOS 端 HLS / 磁力下载方案

## 1. 现状与边界

当前 iOS 客户端（`ios/Shiyun`）已经具备：

- SwiftUI 四页（解析 / 网盘 / 下载 / 设置）与支持开发页，中英双语；
- Go 解析核心经 `gomobile` 打成静态 `ShiyunCore.xcframework`，与 Windows 共用 17 个网盘、视频直链、GitHub、直链与磁力链接识别；
- `DownloadManager` 基于系统 `URLSession` 后台会话（`com.shiyun.app.downloads`）：
  - HTTP/HTTPS 直链、普通网盘直链下载；
  - 已知大小 ≥8MB 的大文件自动拆分为最多 8 个后台 Range 任务并发下载，完成后本地合并；不支持 Range 时回退单连接；
  - 进度、暂停/继续、失败重试、后台完成回调、分享到「文件」；
  - 下载到 `文件 › 我的 iPhone › 拾云 › Downloads`。

**尚未支持**：

| 类型 | 当前表现 | 原因 |
|---|---|---|
| HLS（m3u8）/ DASH | 解析出条目，但 `URLSession` 只能下到索引/分片，无法自动合并和播放 | 没有媒体解复用/合流能力 |
| 磁力 / BT | 解析出条目，但 `URLSession` 不支持 `magnet:` | 没有 BitTorrent 协议栈 |
| SFTP / FTP / ED2K | 部分条目不能下载 | `URLSession` 只支持 HTTP(S) |

iOS 的解析核心不是瓶颈；瓶颈只在**数据面下载引擎**。

## 2. 方案对比

### 方案 A：纯 Apple 系统框架（零原生依赖）

- **HLS**：`AVAssetDownloadURLSession` + `AVAssetDownloadTask`，把无 DRM 的 HLS 存成离线 `.movpkg`，用 `AVPlayer` 离线播放；需要可导出 MP4 时使用 `AVAssetExportSession` 导出到 Downloads。
- **DASH**：AVFoundation 对 DASH 支持有限，需要转成 HLS 或自行下载分片。
- **磁力/BT**：系统没有 BT 协议栈，无法实现。
- 优点：无需编译 C++ 依赖，可直接上架，体积小。
- 缺点：只能覆盖 HLS、无续传分片直写；不能覆盖磁力、ED2K、SFTP；免费个人签名下仍可运行。

### 方案 B：把 TurboDL 原生引擎编成 iOS XCFramework（长期完整方案）

TurboDL 仓库本身是 C++20 共享内核（`native/engine/include/turbodl/engine.h`）并带有 `native/engine/apple/module.modulemap`，但仓库 README 明确列出 Apple 端目前只是 **SDK 构建边界**，不是已验收的 iOS 运行时：

- 需要在 macOS + Xcode 上用 CMake 交叉编译 arm64 真机与 arm64/x86_64 模拟器 slice，合并为 XCFramework；
- 依赖链：`libcurl`（含 HTTP/2/3、FTP、SFTP）、OpenSSL/LibreSSL、nghttp2/3、ngtcp2、libssh2、SQLite、pugixml、libtorrent-rasterbar、Boost headers、FFmpeg（avformat/avcodec/avutil，流媒体复用）；
- 编译脚本 `native/engine/build-*.ps1` 现有 Windows/Android 版本，iOS 需要在 macOS runner 上新增一份 CMake toolchain / shell 脚本；
- Swift 侧可通过 `CTurboDL` 直接调用 C API（`td_engine_*` 任务提交、命令、事件、快照），也可以继续经 Go 桥处理 URL/插件，C API 负责数据面；
- 优点：与 Android/Windows 行为一致，覆盖 HTTP 多连接、HLS/DASH、BT/磁力、FTP/SFTP、断点续传与校验；
- 成本：需要处理 iOS 静态链接、后台挂起（BT 必须 checkpoint）、App Store 审核（BT 功能通常需要额外说明/限制）、FFmpeg LGPL 静态链接合规、包体积增大。

### 方案 C：Swift 原生轻量扩展

- HLS：用 `AVAssetDownloadURLSession` 做离线播放；或自行 HTTP 拉取 m3u8/ts 并用 `AVAssetWriter` 合流成 MP4。
- 磁力：引入 Swift 可用的 libtorrent 绑定（如 SwiftTorrent 封装）或自研最小 DHT/BT 客户端，仅做元数据解析 + 单文件下载，不做做种。
- 优点：不需要引入完整 C++ 内核，容易按需裁剪。
- 缺点：BT 维护成本高，协议边缘情况多，与 TurboDL 行为容易漂移。

## 3. 推荐路线（分阶段）

### Phase 1：HLS/DASH 可用（低风险，快速交付）

1. 在 `downloads.resolveDownloadLink` 结果里保留 `isHls` 与 `quality` 字段（Go 解析已经给出）；
2. iOS 增加 `MediaDownloadBackend`：
   - 对无 DRM HLS：使用 `AVAssetDownloadURLSession`，`AVAssetDownloadTask` 配置 `AVAssetDownloadConfiguration`（iOS 16+），下载到 App 沙盒后导出 MP4 到 Downloads；
   - 对 DASH：先通过 `URLSession` 拉 manifest，使用 `AVAssetWriter` 按分片合流（或先标注“暂不支持 DASH”，避免误下载到一堆分片）；
3. 下载记录增加 `kind: direct | hls | dash | magnet`，UI 明确显示状态；暂停/继续逻辑不改；
4. 增加「HLS 下载」开关，默认开启；失败回退为仅保存 m3u8 链接提示。

### Phase 2：磁力/BT 单文件下载（中等风险）

1. 在 CI 增加 macOS job：用 CMake 编译 TurboDL 引擎的 iOS slice（先只启用最小 HTTP + 纯 BT，不启用 FFmpeg 媒体）；
2. 通过 `CTurboDL` 接入 `td_engine_options` / `td_task_options`：
   - 磁力任务映射为 `torrent_file_or_magnet`，只勾选用户选中的文件；
   - `checkpoint_directory` 指向 Application Support；App 挂起/后台前调用 checkpoint；
   - 默认 `seed_seconds=0`（下载完即停，不长期做种）；
3. Swift `DownloadManager` 抽象为协议，新增 `TurboDLBackend`，保留 URLSession 实现作为直链默认后端；
4. 若短期无法编译完整原生引擎：iOS 设置页对 `magnet:` 链接明确提示“iOS 暂不支持 BT，请复制磁力链接到 Windows/Android 下载”。

### Phase 3：统一多协议数据面

- 用 TurboDL 原生后端承接 HTTP 多连接、HLS/DASH、BT、FTP/SFTP、Metalink；
- iOS 端复用 `td_snapshot` 事件映射进度和状态；重连、限速、断点续传与桌面端一致；
- 体积/内存限制（`buffer_budget_bytes`、并发预算）沿用 TurboDL 现有配置。

## 4. 接口与文件组织建议

```
ios/Shiyun/
  Downloads/
    DownloadBackend.swift      // 协议：prepare / pause / resume / cancel / progress
    URLSessionBackend.swift    // 现有 URLSession 实现（直链）
    MediaBackend.swift         // Phase 1：AVAssetDownloadURLSession（HLS）
    TurboDLBackend.swift       // Phase 2：C API 桥
  Frameworks/
    ShiyunCore.xcframework     // Go 解析（已接入）
    CTurboDL.xcframework       // Phase 2：C++ 引擎（新增）
```

- `DownloadRecord` 增加 `backend`、`mediaKind`、`selectedFileIndexes`、`resumeData`；
- `ResolvedItem.isHls`、`quality`、`audioUrl` 已经能从 Go 桥取得，Swift 侧无需重新解析；
- 下载目录保持 `Documents/Downloads`，这样用户个人证书重签/重装后文件仍在「文件」App 可见。

## 5. 合规与构建注意事项

- TurboDL 为 MIT 许可，可用于 iOS 静态链接，但需要保留其 NOTICE/许可文本；
- 若静态链接 FFmpeg（LGPL-2.1+），需评估 LGPL 的重新链接义务与源码提供方式，或改为动态框架 / 不使用 FFmpeg 的媒体复用路径；
- 磁力/BT 功能可能触发 App Store 审核问询；面向个人证书/侧载分发时可先默认关闭做种；
- CI 需要 `macos-latest`（Xcode）上的新增 job；未配置 Apple 证书时仍只产出**未签名 IPA**，由用户个人证书签名安装；
- 第一阶段不需要修改现有 Go 解析器；如果 Phase 2 原生引擎替代 URLSession，可保留 `ShiyunCore` 仅做解析。

## 6. 验收清单

- [ ] Phase 1：一个公开 HLS 链接解析后能离线播放并导出 MP4；
- [ ] Phase 1：暂停/继续/失败重试/后台完成回调可用；
- [ ] Phase 2：公开磁力链接能只下载选中文件到 Downloads，下载完成不继续做种；
- [ ] Phase 2：App 被杀后重启能继续/恢复任务或安全标记中断；
- [ ] CI：模拟器构建 + 真机 arm64 archive 成功，IPA 仍可由个人证书签名安装；
- [ ] 设置页对暂不支持的类型给出明确提示，而不是静默失败。
