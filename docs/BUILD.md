# 从源码与 GitHub Actions 构建

三端构建统一由 [`.github/workflows/build.yml`](../.github/workflows/build.yml) 完成，不要求本地安装 Android SDK 或 Xcode。

## 触发方式

- 推送到 `main`
- 提交 Pull Request
- 在 GitHub 仓库 **Actions → build → Run workflow** 手动触发

工作流产出三个 artifact：

| Job | Artifact |
|---|---|
| Android APK | `shiyun-android-1.5.6`（`Shiyun-1.5.6-Android-arm64-v8a.apk`） |
| Windows | `shiyun-windows-x64-1.5.6`（`Shiyun-1.5.6-Windows-x64-Setup.exe` 安装版 + `Shiyun-1.5.6-Windows-x64-portable.zip` 便携版） |
| iOS Unsigned IPA | `shiyun-ios-ipa-1.5.6`（`Shiyun-1.5.6-iOS-unsigned.ipa`） |

## Android Job

1. checkout 本仓库与上游 `jiayuxuan123/TurboDL` 的 `v0.8.3-beta.2` 标签；Android 工具链为 JDK 21、Gradle 9.9.3、AGP 9.5.3、Kotlin 2.5.0、Compose BOM 2026.12.00、compileSdk 37.2 / build-tools 37.0.0；
2. 将 TurboDL 各 SDK 模块 `publishToMavenLocal`（当前版本发布为 `dev.turbodl:*:0.8.3-beta.2`，与原生 0.8.3-beta.2 引擎配套使用）；
3. 下载 TurboDL Release 的 `TurboDL-v0.8.3-beta.2-polyglot-local.zip`，把
   `shared-core/android/{arm64-v8a,armeabi-v7a,x86,x86_64}/libturbodl_engine.so`
   整理为 `android-jniLibs/<abi>/libturbodl_engine.so`，作为 `-PshiyunNativePreviewLibraries`；
4. 校验仓库内固定发布证书 `keystore/shiyun-release.jks`（SHA-256 指纹固定，旧测试签名包需卸载一次；当前 Release APK 已核对与仓库 keystore 一致）；
5. 运行 `:core:test :app:testDebugUnitTest :app:verifyApkVersion`，随后用 `keytool -printcert -jarfile` 校验 APK 签名证书 SHA-256 与仓库固定 keystore 一致，再上传到 Release。

> 发布证书与 `keystore.properties` 已随仓库固定提交，用于覆盖安装与自动更新；不要重新生成或替换 `keystore/shiyun-release.jks`。

## Windows Job

1. checkout 本仓库，`actions/setup-go` 读取 `shiyun-mygo/go.mod`；
2. 下载同一 TurboDL 原生包，取 `platforms/windows-x86_64/*.dll`；
3. 运行 `CGO_ENABLED=0 go test ./...`；
4. 通过 `go install github.com/tc-hib/go-winres@v0.3.3` 调用 `go-winres make`，从
   `resources/winres.json` 生成 `yunget_windows_amd64.syso`，嵌入图标（`RT_GROUP_ICON #1`）、
   `resources/shiyun.manifest` 与版本信息资源；
5. `go build` 生成 `Shiyun.exe`（注入 `internal/version.Current=1.5.6`，自动嵌入上述 `.syso`），
   校验 PE 版本号与图标资源，复制 DLL 与 `resources/`，打包便携 ZIP；
6. 用 NSIS 编译 `shiyun-mygo/resources/shiyun-installer.nsi`，产出 `Shiyun-<版本>-Windows-x64-Setup.exe`：
   现代简体中文单窗口安装器（同一窗口内完成安装位置选择 → 立即安装 → 进度 → 完成并启动），
   用户级安装到 `%LOCALAPPDATA%\Programs\Shiyun`，自动关闭旧版并保留已有账号与下载记录；
   升级时对占用的 DLL 先改名再覆盖，支持 `/S` 静默安装与中文卸载向导。
   CI 与本地 `shiyun-mygo/scripts/build-all.ps1` 共用同一份 `.nsi` 脚本。

Windows 的 `turbodl_engine.dll` 来自 TurboDL Release；如需自编译，参考 TurboDL 仓库
`native/engine/build-windows.ps1`。

## iOS Job

TurboDL 的 iOS 框架由 `scripts/build-turbodl-ios.sh` 自包含交叉编译产出：脚本从上游 v0.8.3-beta.2 源码树构建引擎，并自行交叉编译 LibreSSL、curl、nghttp2、nghttp3、ngtcp2、libssh2、pugixml、FFmpeg、libtorrent、Boost 与 SQLite（版本固定，与上游 `native/engine/dependencies.lock.json` 一致），构建前还会应用仓库内 `scripts/patches/turbodl-rate-limit-recovery.patch`（原 fork 提交 e3cbd95 的「限流并发上限自动恢复」补丁，已适配 v0.8.3-beta.2），再用 `libtool` 合并静态库并打包 `CTurboDL.xcframework`，不依赖外部 fork。

1. `go install golang.org/x/mobile/cmd/{gomobile,gobind}@latest`，`brew install xcodegen`；
2. 在 `shiyun-mygo/` 执行：

   ```bash
   gomobile bind -target=ios -prefix Shiyun \
     -o ../ios/Frameworks/ShiyunCore.xcframework ./mobilebridge
   ```

   生成模块 `ShiyunCore`、前缀 `Shiyun` 的静态 XCFramework（Swift 侧调用
   `ShiyunCoreCore`，JSON 与 Go 解析核心交换数据）；
3. `cd ios && xcodegen generate` 生成 `Shiyun.xcodeproj`（`project.yml` 是唯一工程源）；当前 iOS job 使用 `macos-15-intel` 以避开 arm64 公共 runner 排队，后续需迁移到受支持的 runner；
4. `xcodebuild archive ... CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO`；
5. 将 `Shiyun.app` 放入 `Payload/` 压缩为 `Shiyun-<版本>-iOS-unsigned.ipa`（未签名 IPA）。

## 本地开发

```bash
# Go 后端 + 解析核心测试（Windows/Linux/macOS 均可）
cd shiyun-mygo
CGO_ENABLED=0 go test ./...

# 仅 iOS 解析桥编译检查（Windows 上可做纯编译检查）
CGO_ENABLED=0 go build ./mobilebridge

# Windows 安装器「浏览...」自定义目录冒烟测试（需要本地 NSIS 3.x）
powershell -ExecutionPolicy Bypass -File shiyun-mygo/scripts/test-installer-browse.ps1
```

安装器冒烟测试会使用沙盒副本（隔离注册表与快捷方式、不结束正在运行的拾云），
在 Downloads 下创建临时目标目录并走真实文件夹选择器，验证路径回填、安装落盘、
注册表 `InstallLocation`、完成页路径与卸载清理，结束后自动清理临时目录。

Android 端本地构建需要 JDK 21、Android SDK 37.2 / build-tools 37.0.0、TurboDL 的 Maven 依赖与原生库，
步骤与上游一致，详见 `app/build.gradle.kts` 与工作流。
