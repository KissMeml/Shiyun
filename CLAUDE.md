# 拾云 Shiyun 开发约定

- 本项目是基于 [YunGet](https://github.com/jiayuxuan123/YunGet)（AGPL-3.0）的独立二开分支，不是上游官方仓库，也不要向上游仓库提交改动。
- 保留根目录 `LICENSE`、`NOTICE` 与源码中的上游版权声明。
- 三端目标：Android（Kotlin/Compose）、Windows（Go/MyGo + TurboDL）、iOS（SwiftUI + Go `gomobile` 解析桥）。
- 产品不包含上游的匿名统计、社区、版本策略、默认插件源与官网下载 CDN；不要重新引入 `*.yunget.yunl.us.ci` 或默认 `jiayuxuan123/YunGet-Plugins` 端点。
- 所有构建都在 GitHub Actions 完成（见 `.github/workflows/build.yml`）；本地没有 Android SDK / Xcode 时不要假设能出安装包。
- iOS 交付物是**未签名 IPA**，由用户用个人证书（Sideloadly / AltStore / 爱思助手等）自签安装；不要在没有 secrets 的情况下声称已签名。
- 界面文案默认中文，核心界面提供英文；新增文案用 `L10n.t("中文", "English")`（iOS），Android/Windows 保持等价对照。
- 改动后至少运行：`cd shiyun-mygo && go test ./...`，并等待 GitHub Actions 三端任务通过。
