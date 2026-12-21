# 拾云 Shiyun 1.0.8 正式版

三端同步更新：Android、iOS、Windows。

## 本版更新

- **适配 TurboDL 0.7.0 原生内核（提速重点）**：从 0.6.3 跨版本升级到 0.7.0；官方 A/B 数据显示 Windows 1 GiB 16 连接吞吐约 3.3 倍、64 连接约 2.4 倍、256 连接 + 自动并发约 3.5 倍，CPU 占用下降约 7 成，尾段收尾延迟从约 2.9 秒降到 0.09 秒；
- **修复 0.6.3 尾段掉速**：包含 0.6.4 的 `assist_tail` / `adaptive::range_span` 重构，60%→80% 阶段活跃连接不再衰减；
- **内核内存与恢复能力**：0.7.0 引入写队列零分配快路径、分级缓冲与共享连接池，降低高并发内存占用；改进断点续传、416 恢复与坏块局部修复，下载大文件更稳；
- **构建适配**：CI 改用 `TurboDL-v0.7.0-polyglot-local.zip`，从 `shared-core/android/*` 整理 Android JNI 库、从 `platforms/windows-x86_64/*.dll` 取 Windows DLL；Android SDK 依赖升级到 `dev.turbodl:*:0.7.0`；
- 三端版本同步升级到 1.0.8（Android versionCode 10，iOS build 10）。

> iOS 端不包含 TurboDL 原生数据面，本次仍为版本同步；Windows 图标与安装器资源目录修复继续保留。

## 下载说明

- **Android**：`Shiyun-1.0.8-Android-arm64-v8a.apk`（arm64-v8a 单包，固定发布签名）
- **Windows 10/11 x64**：`Shiyun-1.0.8-Windows-x64-Setup.exe`（安装版）或 `Shiyun-1.0.8-Windows-x64-portable.zip`（便携版）
- **iOS 15+**：`Shiyun-1.0.8-iOS-unsigned.ipa`（未签名 IPA，使用自己的 Apple ID / 个人证书签名安装）
