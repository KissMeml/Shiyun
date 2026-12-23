# 拾云 Shiyun 1.4.9 正式版

三端同步更新：Android、iOS、Windows。

## 本版更新

- **新增三端官网入口与官网**：
  - 官网使用 GitHub Pages 静态托管（源码位于仓库 `docs/`），包含三端下载、功能说明与官方公告；
  - Android、iOS、Windows 均在设置/关于页提供「拾云官网」按钮，Windows 侧边栏同时增加官网快捷入口；
  - 三端统一链接：`https://kissmeml.github.io/Shiyun/`。
- **官方公告补齐三端**：
  - 仓库新增 `announcements.json`，三端统一从该文件拉取公告；
  - Windows 修复公告源失效问题，支持自定义镜像 + 内置 GitHub 镜像 + 直连 raw 回退与本机离线缓存；
  - Android 对齐默认镜像链；iOS 新增「拾云官方公告」页面（解析页工具栏与设置页均可进入），支持镜像拉取、本机离线缓存、置顶/重要标记与已读状态。
- **Windows 安装器美化**：
  - 全新品牌渐变头图与 660×460 现代单窗口版式，优化字体层级、间距与按钮布局；
  - 保留安装目录浏览、桌面快捷方式、静默安装 `/S` 与覆盖升级保留数据；
- **Windows「我的网盘」平台图标**：
  - 左侧网盘列表改用官方平台图标（夸克、百度、UC、迅雷、139、123、115、光鸭、蓝奏等），无素材平台保留圆角字标兜底；
- 包含 1.4.8 的下载中界面闪烁 / 按钮无响应修复，以及 1.4.6–1.4.7 的迅雷凭据、分享解析与 502 重试修复；
- 三端版本同步升级到 1.4.9（Android versionCode 59，iOS build 59）。

## 下载说明

- **Android**：`Shiyun-1.4.9-Android-arm64-v8a.apk`（arm64-v8a 单包，固定发布签名）
- **Windows 10/11 x64**：`Shiyun-1.4.9-Windows-x64-Setup.exe`（安装版）或 `Shiyun-1.4.9-Windows-x64-portable.zip`（便携版）
- **iOS 15+**：`Shiyun-1.4.9-iOS-unsigned.ipa`（未签名 IPA，使用自己的 Apple ID / 个人证书签名安装）
