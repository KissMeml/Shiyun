# 拾云 Shiyun 1.0.14 正式版

三端同步更新：Android、iOS、Windows。

## 本版更新

- **修复打开应用自动检测更新没有弹窗的问题**：
  - Android：除「仅手动检查」外，每次打开应用（含从后台恢复）都执行启动检查，不再被旧版保存的 `daily/weekly` 配置或当天检查时间戳拦截；
  - Android 检测源新增 **GitHub 镜像回退**：`api.github.com` 直连失败（限流/不可达）时自动改用 `cdn.gh-proxy.org` 获取 Release 列表；iOS 同步增加镜像回退；
  - Windows：GitHub API 检查增加镜像回退；启动发现新版本直接弹出更新弹窗；
- **Android 四拼块慢速开屏**：图标按 2×2 拆成 4 块，从四角带旋转缩放错峰滑入拼合，拼合约 1.6 秒、整个开屏约 2.2 秒；
- **Android 三端自动更新提示**：发现新版本弹窗后可直接下载安装；点「稍后」不会在同一次使用中反复弹出；
- 三端版本同步升级到 1.0.14（Android versionCode 16，iOS build 16）。

## 下载说明

- **Android**：`Shiyun-1.0.14-Android-arm64-v8a.apk`（arm64-v8a 单包，固定发布签名）
- **Windows 10/11 x64**：`Shiyun-1.0.14-Windows-x64-Setup.exe`（安装版）或 `Shiyun-1.0.14-Windows-x64-portable.zip`（便携版）
- **iOS 15+**：`Shiyun-1.0.14-iOS-unsigned.ipa`（未签名 IPA，使用自己的 Apple ID / 个人证书签名安装）
