# 拾云 Shiyun 1.0.16 正式版

三端同步更新：Android、iOS、Windows。

## 本版更新

- **自动检测更新提速**：
  - Android 更新检查使用更短的单次连接/读取超时（4s/8s），直连 `api.github.com` 被墙或超时后约 4 秒即回退 `cdn.gh-proxy.org` 镜像，不再等 12 秒以上；
  - 修复 1.0.15 前 `ON_RESUME` 取消更新请求的问题（改用 `Channel` 触发），在设备上实测 1.0.15 打开即弹出 `v1.0.16` 更新弹窗；
- GitHub API 直连失败时 Android / iOS / Windows 均自动走镜像回退；
- 保留 Android 四拼块慢速开屏、直接切换 Tab、更通透的底部玻璃栏；
- 三端版本同步升级到 1.0.16（Android versionCode 18，iOS build 18）。

## 下载说明

- **Android**：`Shiyun-1.0.16-Android-arm64-v8a.apk`（arm64-v8a 单包，固定发布签名）
- **Windows 10/11 x64**：`Shiyun-1.0.16-Windows-x64-Setup.exe`（安装版）或 `Shiyun-1.0.16-Windows-x64-portable.zip`（便携版）
- **iOS 15+**：`Shiyun-1.0.16-iOS-unsigned.ipa`（未签名 IPA，使用自己的 Apple ID / 个人证书签名安装）
