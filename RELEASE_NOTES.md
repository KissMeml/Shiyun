# 拾云 Shiyun 1.2.12 正式版

三端同步更新：Android、iOS、Windows。

## 本版更新

- **iOS 下载支持真正断点续传与后台恢复**：
  - 下载引擎从 `URLSessionDownloadTask` 改为 `URLSessionDataTask` 流式写入分片文件，收到数据即落盘，不再依赖临时文件；
  - 切到后台时自动暂停挂起任务并保留已下载分片，回到前台自动继续；
  - 失败、暂停后重试/继续按分片现有文件大小发送 HTTP Range 续传，不再清空进度从头下载；
  - App 被系统终止后重启，任务恢复为「已暂停」并保留断点，点继续从上次进度恢复；
  - 服务器忽略 Range 返回 200 时自动清空该连接重下，分片场景自动降级单连接；
- **保留 1.2.11** 的「打开文件夹」按钮与 Downloads 目录跳转；
- **保留 1.2.10/1.2.9/1.2.8** 的目录定位、16 分片并发提速、iOS 15 保存修复、删除按钮优化；
- 三端版本同步升级到 1.2.12（Android versionCode 46，iOS build 46）。

## 下载说明

- **Android**：`Shiyun-1.2.12-Android-arm64-v8a.apk`（arm64-v8a 单包，固定发布签名）
- **Windows 10/11 x64**：`Shiyun-1.2.12-Windows-x64-Setup.exe`（安装版）或 `Shiyun-1.2.12-Windows-x64-portable.zip`（便携版）
- **iOS 15+**：`Shiyun-1.2.12-iOS-unsigned.ipa`（未签名 IPA，使用自己的 Apple ID / 个人证书签名安装）
