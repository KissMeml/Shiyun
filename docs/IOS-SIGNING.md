# iOS 个人证书签名安装

GitHub Actions 的 iOS 任务只产出**未签名 IPA**（`Shiyun-1.4.24-iOS-unsigned.ipa`），不包含任何 Apple 证书、描述文件或账号信息。这样任何人都可以用自己的 Apple ID / 个人开发者证书签名安装，仓库也不需要保存敏感凭据。

## 方式一：电脑端 Sideloadly（Windows / macOS）

1. 安装 [Sideloadly](https://sideloadly.io/) 与 iTunes / Apple Devices（Windows 需要）；
2. 用数据线连接 iPhone，信任电脑；
3. 把 `Shiyun-1.4.24-iOS-unsigned.ipa` 拖入 Sideloadly；
4. Apple ID 填入你自己的账号（免费个人账号即可）；
5. 点击 Start，输入 Apple ID 密码与双重认证验证码；
6. 首次安装后，在 iPhone **设置 → 通用 → VPN 与设备管理** 中信任对应开发者证书。

## 方式二：AltStore / SideStore

1. 在电脑安装 AltServer，或直接在 iPhone 安装 SideStore；
2. 使用 AltStore / SideStore 的 “My Apps → +” 选择未签名 IPA；
3. 使用你的 Apple ID 签名安装；
4. 免费账号签名的应用 7 天后过期，需要重新签名（AltStore/SideStore 可自动续签）。

## 方式三：爱思助手（Windows）

1. 打开爱思助手 → 工具箱 → **IPA 签名**；
2. 添加 `Shiyun-1.4.24-iOS-unsigned.ipa`，使用自己的 Apple ID 签名；
3. 连接设备安装签名后的 IPA。

## 注意

- 免费 Apple ID 签名的应用有效期为 **7 天**，Bundle ID 为 `com.shiyun.app`；
- 如果提示 Bundle ID 冲突，可在签名工具中修改 Bundle ID 后缀；
- iOS 端下载统一接入 TurboDL 完整协议引擎（由 CI 编译 `CTurboDL.xcframework`，含 HLS/DASH、磁力/BT、FTP/SFTP）；iOS 26+ 界面使用系统原生 Liquid Glass；
- 若以后要在 CI 自动签名，需要配置以下 GitHub Secrets 并扩展工作流：
  - `IOS_P12_BASE64`、`IOS_P12_PASSWORD`
  - `IOS_PROVISIONING_PROFILE_BASE64`
  - `IOS_TEAM_ID`、`IOS_KEYCHAIN_PASSWORD`
  - 以及对应的 ExportOptions.plist（ad-hoc / development）。
