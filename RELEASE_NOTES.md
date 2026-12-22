# 拾云 Shiyun 1.0.17 正式版

三端同步更新：Android、iOS、Windows。

## 本版更新

- **Android 按钮与选中态颜色提示统一**：
  - 下载页「下载中 / 已完成」切换改为自定义分段 Tab：选中态使用主题 Primary 填充 + 白字，未选中态使用中性底 + 描边，状态一眼可辨；
  - 全局 `PrimaryTabRow` / `Tab`、筛选 `FilterChip`、分段按钮 `SegmentedButton` 的选中态统一使用主题 Primary 强调色；未选中态增加细描边；
  - `OutlinedButton` 现在真正绘制主题色描边并带轻微主题色底，`FilledTonalButton` / `FilledTonalIconButton` 使用 `primaryContainer` 着色，`IconButton` / `FilledIconButton` 正确向图标传播内容色；
  - 感谢页赞赏方式切换、123 登录页与社区页 Tab 同步使用统一配色；
- 保留 1.0.16 的自动更新检查修复（启动检查、镜像回退、约 5 秒内弹出新版本提示）；
- Android 保留四拼块慢速开屏与更通透的底部玻璃栏；
- 三端版本同步升级到 1.0.17（Android versionCode 19，iOS build 19）。

## 下载说明

- **Android**：`Shiyun-1.0.17-Android-arm64-v8a.apk`（arm64-v8a 单包，固定发布签名）
- **Windows 10/11 x64**：`Shiyun-1.0.17-Windows-x64-Setup.exe`（安装版）或 `Shiyun-1.0.17-Windows-x64-portable.zip`（便携版）
- **iOS 15+**：`Shiyun-1.0.17-iOS-unsigned.ipa`（未签名 IPA，使用自己的 Apple ID / 个人证书签名安装）
