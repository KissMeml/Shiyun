# 拾云 Shiyun 1.0.26 正式版

三端同步更新：Android、iOS、Windows。

## 本版更新

- **同步 YunGet v2.8.16 核心更新**（保留拾云独立分支与去云取化约束，未引入统计/社区/官网 CDN）：
  - **混合多链接识别**：Android 与 Windows 解析器支持从群聊/多行/同行文本中提取并去重全部链接，按“本链接至下一条链接前”的就近上下文配对提取码，避免串码；解析页增加批量链接预检列表；
  - **移动云盘 / 115 域名修复**：新增 `caiyun.139.com`、`sharewap`、`link` 等新版链接格式，补齐 `115cdn.net`、`115rc.com` 下载域名归属；115 下载任务补上 `platform = "pan115"`；
  - **夸克/UC 临时转存清理**：PC/Go 端提取直链失败后立即清理残留临时转存目录，避免反复重试占满网盘空间；
  - **Android 缓存与内存**：启动后异步清理过期更新包/日志/孤儿媒体临时目录；远程图片缓存改为 24 MiB 字节上限并响应 `onTrimMemory`；
  - **Snackbar 队列防死锁**：改用有界队列 + 栈顶宿主独占消费，修复检查更新时多宿主卡死；设置页检查更新增加“检查中/结果”内联状态；
  - **预测性返回与转场**：更新 `PredictiveBackContainer` 并新增统一二级页弹簧容器 `YunSubpageOverlay`；
  - **Windows 后端**：任务状态 300ms 防抖写盘、状态文件 SHA-256 脏检查跳过重复加密落盘、修复速度历史切片泄漏、启动异步清理旧更新缓存、修复启动自动查更期间手动查更被吞；
- 保留 1.0.25 的 MiuiX 默认蓝白配色与 1.0.24 的 Android 12 RuntimeShader 崩溃修复；
- 三端版本同步升级到 1.0.26（Android versionCode 28，iOS build 28）。

## 下载说明

- **Android**：`Shiyun-1.0.26-Android-arm64-v8a.apk`（arm64-v8a 单包，固定发布签名）
- **Windows 10/11 x64**：`Shiyun-1.0.26-Windows-x64-Setup.exe`（安装版）或 `Shiyun-1.0.26-Windows-x64-portable.zip`（便携版）
- **iOS 15+**：`Shiyun-1.0.26-iOS-unsigned.ipa`（未签名 IPA，使用自己的 Apple ID / 个人证书签名安装）
