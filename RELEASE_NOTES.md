# 拾云 Shiyun 1.0.5 正式版

三端同步更新：Android、iOS、Windows。

## 本版更新

- **iOS 新增原生 HLS 下载引擎**：`HlsDownloader` 解析 m3u8（master / media），自动选择最高带宽子流，4 并发下载分片；支持相对地址、`EXT-X-MAP`（fMP4）、`EXT-X-BYTERANGE` 与 `EXT-X-KEY: AES-128`（显式或按序号推导 IV）；
- **HLS 合并与播放**：分片按顺序合并；TS 流尝试用 `AVAssetExportSession` 重封装为 MP4，无法重封装时保留原始 `.ts`；下载完成保存在「文件」App 的 Downloads 目录；
- **HLS 任务交互**：下载页新增 HLS 状态与不确定进度条，支持暂停/继续、失败重试、移除与分享；
- **暂不支持类型明确提示**：iOS 上遇到磁力 / BT 链接会直接提示前往 Android / Windows 下载，不再出现 `URLSession` 下载失败的模糊报错；DASH / FTP / SFTP 仍待后续接入；
- 三端版本同步升级到 1.0.5（Android versionCode 7，iOS build 7）。

## 下载说明

- **Android**：`Shiyun-1.0.5-Android-arm64-v8a.apk`（arm64-v8a 单包，固定发布签名）
- **Windows 10/11 x64**：`Shiyun-1.0.5-Windows-x64-Setup.exe`（安装版）或 `Shiyun-1.0.5-Windows-x64-portable.zip`（便携版）
- **iOS 15+**：`Shiyun-1.0.5-iOS-unsigned.ipa`（未签名 IPA，使用自己的 Apple ID / 个人证书签名安装）
