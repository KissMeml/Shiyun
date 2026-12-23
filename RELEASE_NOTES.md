# 拾云 Shiyun 1.4.4 正式版

三端同步更新：Android、iOS、Windows。

## 本版更新

- **更新下载默认增加 GitHub 镜像回退，国内更易拉到更新包**：
  - 默认镜像候选：`cdn.gh-proxy.org`、`gh-proxy.com`、`ghproxy.net`，依次尝试后回退 GitHub 原链；
  - Android：完整包与增量补丁都走多镜像候选链，设置里的自定义镜像前缀优先；
  - Windows：默认也走内置镜像列表，不再需要手动填写镜像前缀；补全检查更新与下载的回退测试；
  - iOS：更新检测使用同一组镜像候选；点「前往更新」优先打开镜像 IPA 下载，拿不到 IPA 时回退 GitHub Release 页面；
- 包含 1.4.3 的 Android 多选底部操作栏遮挡修复；
- 包含 1.4.2 的 Windows 现代中文单窗口安装器、1.4.1 的 iOS 退出登录清理 WebView 会话修复、三端首次启动引导、iOS 官方平台图标与下载卡片新布局；
- 三端版本同步升级到 1.4.4（Android versionCode 54，iOS build 54）。

## 下载说明

- **Android**：`Shiyun-1.4.4-Android-arm64-v8a.apk`（arm64-v8a 单包，固定发布签名）
- **Windows 10/11 x64**：`Shiyun-1.4.4-Windows-x64-Setup.exe`（安装版）或 `Shiyun-1.4.4-Windows-x64-portable.zip`（便携版）
- **iOS 15+**：`Shiyun-1.4.4-iOS-unsigned.ipa`（未签名 IPA，使用自己的 Apple ID / 个人证书签名安装）
