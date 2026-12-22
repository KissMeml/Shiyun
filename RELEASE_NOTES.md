# 拾云 Shiyun 1.0.30 正式版

三端同步更新：Android、iOS、Windows。

## 本版更新

- **修复迅雷网页登录页在手机上只显示宣传轮播/登录框被挤出屏幕**：
  - Android 与 iOS 改为移动版登录入口 `https://pan.xunlei.com/login` + 移动 UA，进入后点「登录查看我的云盘」即可打开移动登录页；
  - 放开官方页面 `user-scalable=no` 限制，支持双指缩放；OAuth 仍使用同一网页 client_id，登录后可正常提取 token；
- **修复迅雷账号密码登录触发安全验证后短信发送失败（错误 13 / 1007）**：
  - 原因：`review_panel` 安全挑战与设备指纹绑定，但后续 `sendsms`/`smslogin` 重新生成了新的 deviceId 且丢失 review 的 creditkey，服务端返回「身份信息已失效[13]」；
  - 修复：Android 仓库与 Go 解析桥均复用密码登录的同一 deviceId，并透传 reviewurl 里的 creditkey/token；`/v3/sendsms` 改用手动 JSON 解析兼容 errorCode 字符串/数字；触发安全验证时返回可操作提示而不是「拉取验证页面[1007]」；
  - 保留网页登录、账号密码、短信验证码三种迅雷登录方式；
- 保留 1.0.29 iOS 老系统轻量第一版 UI、1.0.28 迅雷网页登录/缩放/下载提示、1.0.26 YunGet v2.8.16 核心同步、1.0.25 MiuiX 蓝白配色、1.0.24 Android 12 崩溃修复；
- 三端版本同步升级到 1.0.30（Android versionCode 32，iOS build 32）。

## 下载说明

- **Android**：`Shiyun-1.0.30-Android-arm64-v8a.apk`（arm64-v8a 单包，固定发布签名）
- **Windows 10/11 x64**：`Shiyun-1.0.30-Windows-x64-Setup.exe`（安装版）或 `Shiyun-1.0.30-Windows-x64-portable.zip`（便携版）
- **iOS 15+**：`Shiyun-1.0.30-iOS-unsigned.ipa`（未签名 IPA，使用自己的 Apple ID / 个人证书签名安装）
