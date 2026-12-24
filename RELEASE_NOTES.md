# 拾云 Shiyun 1.4.21 正式版

## iOS 下载并发恢复修复

- 从 iOS 1.4.20 完整日志定位：大文件（3.3GB）256 线程任务启动时遇到 UC 429/503 后，引擎把按源限流上限 `rate_limit_ceiling` 逐次减半到 32，而旧恢复逻辑必须等 8 个完整 Range 请求成功结束；16MB 分片在 1.5MB/s 下要数分钟才完成，导致连接数长时间卡在 32（约 1.5MB/s），手动暂停再继续重置限流后才恢复到 256 线程、7MB/s。
- 修复：TurboDL 引擎增加按时间的限流并发恢复探测。安静期后自动向上试探（约 +50%），探测期间无新 429/503 则在 1.2 秒后确认并继续爬升；若探测被拒则回退到上次安全并发并把探测间隔翻倍（上限 30 秒），不消耗任务重试次数，也不会把任务打成失败。
- iOS 引擎缓存版本递增，重新构建 XCFramework。
- 包含 1.4.20 的 Windows 响应式下载进度（修复暂停按钮悬停闪烁与点击丢失）与 1.4.19 的检查更新入口。

## 下载

- **Android**：`Shiyun-1.4.21-Android-arm64-v8a.apk`（arm64-v8a 单包，固定发布签名）
- **Windows 10/11 x64**：`Shiyun-1.4.21-Windows-x64-Setup.exe`（安装版）或 `Shiyun-1.4.21-Windows-x64-portable.zip`（便携版）
- **iOS 15+**：`Shiyun-1.4.21-iOS-unsigned.ipa`（未签名 IPA，使用自己的 Apple ID / 个人证书签名安装）

## 版本

- 三端版本同步升级到 1.4.21（Android versionCode 71，iOS build 71）。
