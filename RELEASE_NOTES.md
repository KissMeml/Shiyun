# 拾云 Shiyun 1.0.15 正式版

三端同步更新：Android、iOS、Windows。

## 本版更新

- **修复 Android 自动检测更新弹窗不出现**：此前 `ON_RESUME` 会让 `LaunchedEffect` 的 key 变化，导致刚开始的更新请求被取消（`last_update_check_at_ms` 已写入，但网络请求中断，弹窗永不出现）；现在改用 `Channel` 触发检查，请求不会因生命周期事件被取消；
- **自动检查策略**：除「仅手动检查」外，每次打开应用（含从后台恢复）都执行启动检查；GitHub API 直连失败时自动回退 `cdn.gh-proxy.org`，并在设备 1.0.14 → 测试版本上实测弹窗正常出现；
- Windows 与 iOS 的自动检测更新及镜像回退保留；
- Android 保留 2×2 四拼块慢速开屏（约 2.2 秒）、直接切换 Tab 与更通透的底部玻璃栏；
- 三端版本同步升级到 1.0.15（Android versionCode 17，iOS build 17）。

## 下载说明

- **Android**：`Shiyun-1.0.15-Android-arm64-v8a.apk`（arm64-v8a 单包，固定发布签名）
- **Windows 10/11 x64**：`Shiyun-1.0.15-Windows-x64-Setup.exe`（安装版）或 `Shiyun-1.0.15-Windows-x64-portable.zip`（便携版）
- **iOS 15+**：`Shiyun-1.0.15-iOS-unsigned.ipa`（未签名 IPA，使用自己的 Apple ID / 个人证书签名安装）
