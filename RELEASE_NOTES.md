# 拾云 Shiyun 1.2.9 正式版

三端同步更新：Android、iOS、Windows。

## 本版更新

- **iOS 下载速度优化**：
  - 单任务分片并发从 8 提升到 16，最小分片从 4MB 降到 2MB，大文件更快进入多连接并行下载；
  - 设置 `httpMaximumConnectionsPerHost = 16`，解除 URLSession 默认每 host 6 条连接的分片排队瓶颈；
  - HLS 分片并发从 4 提升到 8，连接上限同步提升到 8；
  - 多连接失败时仍自动回退单连接，并保留 1.2.8 的 iOS 15 前台 URLSession 保存修复；
- **保留 1.2.8** 的 iOS 15 临时文件无权限修复、取消回调误判修复、下载页 44pt 删除按钮与右滑删除；
- **保留 1.2.7/1.2.6** 的旧失败自动重试、分片降级、诊断日志、保存到文件与三级保存兜底；
- 三端版本同步升级到 1.2.9（Android versionCode 43，iOS build 43）。

## 下载说明

- **Android**：`Shiyun-1.2.9-Android-arm64-v8a.apk`（arm64-v8a 单包，固定发布签名）
- **Windows 10/11 x64**：`Shiyun-1.2.9-Windows-x64-Setup.exe`（安装版）或 `Shiyun-1.2.9-Windows-x64-portable.zip`（便携版）
- **iOS 15+**：`Shiyun-1.2.9-iOS-unsigned.ipa`（未签名 IPA，使用自己的 Apple ID / 个人证书签名安装）
