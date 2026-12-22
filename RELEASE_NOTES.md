# 拾云 Shiyun 1.0.18 正式版

三端同步更新：Android、iOS、Windows。

## 本版更新

- **Android 底部液态玻璃栏优化**：
  - 页面内容改为延伸到悬浮底栏下方，`layerBackdrop` 现在能真实采样并模糊背后的列表/卡片，不再只是在纯色背景上叠一层灰底；
  - 悬浮胶囊底色透明度调整为 0.20、背景模糊半径提升到 12dp；不支持 RuntimeShader 的设备退回 0.72 半透明底；
  - 选中项改为主题色淡染，和全局按钮/选中态配色保持一致；
  - 解析 / 网盘 / 下载 / 设置 四个 Tab 的列表底部留白统一加大到 112dp，最后一项可以完整滚到悬浮栏上方；
- 保留 1.0.17 的全局按钮颜色提示、1.0.16 的自动更新检查修复、四拼块慢速开屏与 TurboDL 0.7.0；
- 三端版本同步升级到 1.0.18（Android versionCode 20，iOS build 20）。

## 下载说明

- **Android**：`Shiyun-1.0.18-Android-arm64-v8a.apk`（arm64-v8a 单包，固定发布签名）
- **Windows 10/11 x64**：`Shiyun-1.0.18-Windows-x64-Setup.exe`（安装版）或 `Shiyun-1.0.18-Windows-x64-portable.zip`（便携版）
- **iOS 15+**：`Shiyun-1.0.18-iOS-unsigned.ipa`（未签名 IPA，使用自己的 Apple ID / 个人证书签名安装）
