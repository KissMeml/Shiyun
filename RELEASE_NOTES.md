# 拾云 Shiyun 1.4.17 正式版

## 修复

- **iOS 删除已完成任务会中断正在下载的任务**：根因是 TurboDL 每次启动都重建引擎、任务 ID 从 1 重新递增，而历史已完成记录仍保留上次的 `engineTaskId`。删除旧任务时用这个过期的 ID 调用了取消命令，正好打在新任务上。现在启动时会清空所有历史引擎任务 ID，删除终态任务只做 forget，不再 cancel，并在任务进入终态后回收引擎表项。
- **iOS 开屏动画错位**：四块图标之前全部叠在中心而不是分布在四个象限。已改为 2×2 网格定位，四块从四角带旋转/缩放滑入并拼合，再淡入完整图标。
- 包含 1.4.16 的 iOS 下载参数对齐、后台保活、UC 下载头对齐与全量日志查看/导出。

## 下载

- **Android**：`Shiyun-1.4.17-Android-arm64-v8a.apk`（arm64-v8a 单包，固定发布签名）
- **Windows 10/11 x64**：`Shiyun-1.4.17-Windows-x64-Setup.exe`（安装版）或 `Shiyun-1.4.17-Windows-x64-portable.zip`（便携版）
- **iOS 15+**：`Shiyun-1.4.17-iOS-unsigned.ipa`（未签名 IPA，使用自己的 Apple ID / 个人证书签名安装）

## 版本

- 三端版本同步升级到 1.4.17（Android versionCode 67，iOS build 67）。
