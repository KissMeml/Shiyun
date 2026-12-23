# 拾云 Shiyun 1.4.7 正式版

三端同步更新：Android、iOS、Windows。

## 本版更新

- **修复 Windows 迅雷云盘看不到文件夹**：
  - 识别旧版保存的原始 Cookie 凭据（`deviceid=...; sessionid=...`），不再把整串 Cookie 当作 Bearer token 发送；
  - 迅雷网盘列表、重命名、转存、移动、创建分享、取下载链接统一校验登录态，失效时明确提示重新登录迅雷云盘，不再静默显示空列表；
  - 旧版 Cookie 无法恢复 access_token，更新后在「我的网盘 → 迅雷云盘」重新走一次网页登录即可；
- **修复迅雷分享文案与文件夹解析**：
  - 修复粘贴完整迅雷分享文案时，「提取码: xxxx」和「复制这段内容后打开手机迅雷App」被误判成夸克口令、触发第三方口令接口 502 的问题；
  - 分享解析和分享子目录在登录态无效时自动回退匿名网页通道，公开分享仍可正常显示文件夹；
  - 对迅雷接口偶发 502/503/504/429 自动重试；创建分享/转存/移动失败时返回服务端具体错误；
- **登录态与验证码健壮性**：
  - 迅雷 captcha 按接口 action 单独初始化，遇到 `captcha_invalid` 自动刷新重试；
  - 对齐 Android 的网盘列表参数（`with_audit=true&thumbnail_size=SIZE_SMALL`）；
  - 修正 Windows 迅雷网页登录提取的设备 ID 与验证码字段解析；
- 三端版本同步升级到 1.4.7（Android versionCode 57，iOS build 57）。

## 下载说明

- **Android**：`Shiyun-1.4.7-Android-arm64-v8a.apk`（arm64-v8a 单包，固定发布签名）
- **Windows 10/11 x64**：`Shiyun-1.4.7-Windows-x64-Setup.exe`（安装版）或 `Shiyun-1.4.7-Windows-x64-portable.zip`（便携版）
- **iOS 15+**：`Shiyun-1.4.7-iOS-unsigned.ipa`（未签名 IPA，使用自己的 Apple ID / 个人证书签名安装）
