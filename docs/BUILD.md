# 从源码与 GitHub Actions 构建

三端构建统一由 [`.github/workflows/build.yml`](../.github/workflows/build.yml) 完成，不要求本地安装 Android SDK 或 Xcode。

## 触发方式

- 推送到 `main`
- 提交 Pull Request
- 在 GitHub 仓库 **Actions → build → Run workflow** 手动触发

工作流产出三个 artifact：

| Job | Artifact |
|---|---|
| Android APK | `shiyun-android-0.1.0`（4 个 APK：universal / arm64-v8a / armeabi-v7a / x86_64） |
| Windows | `shiyun-windows-x64-0.1.0`（`Shiyun-0.1.0-x64-Setup.exe` NSIS 安装版 + `Shiyun-0.1.0-windows-x64-portable.zip` 便携版） |
| iOS Unsigned IPA | `shiyun-ios-ipa-0.1.0`（未签名 IPA） |

## Android Job

1. checkout 本仓库与 `jiayuxuan123/TurboDL` 标签 `v0.6.3`；
2. 将 TurboDL 各 SDK 模块 `publishToMavenLocal`（当前标签发布为 `dev.turbodl:*:0.6.2`，与原生 0.6.3 引擎配套使用）；
3. 下载 TurboDL Release 的 `TurboDL-v0.6.3-native-windows-android.zip`，取
   `android-jniLibs/` 作为 `-PshiyunNativePreviewLibraries`；
4. 生成临时 CI 签名证书（仅用于测试安装，**不是正式发布签名**，每次构建都会变化）；
5. 运行 `:core:test :app:testReleaseUnitTest :app:verifyApkVersion`。

> 正式发布签名请配置仓库 Secrets 与 `keystore.properties` 步骤，不要提交 keystore。

## Windows Job

1. checkout 本仓库，`actions/setup-go` 读取 `shiyun-mygo/go.mod`；
2. 下载同一 TurboDL 原生包，取 `windows-x64/*.dll`；
3. 运行 `CGO_ENABLED=0 go test ./...`；
4. `go build` 生成 `Shiyun.exe`（注入 `internal/version.Current=0.1.0`），复制 DLL 与
   `resources/`，打包便携 ZIP；
5. 用 NSIS 编译 `shiyun-mygo/resources/shiyun-installer.nsi`，产出 `Shiyun-<版本>-x64-Setup.exe`
   （用户级安装到 `%LOCALAPPDATA%\Programs\Shiyun`，保留已有账号与下载记录）。

Windows 的 `turbodl_engine.dll` 来自 TurboDL Release；如需自编译，参考 TurboDL 仓库
`native/engine/build-windows.ps1`。

## iOS Job

1. `go install golang.org/x/mobile/cmd/{gomobile,gobind}@latest`，`brew install xcodegen`；
2. 在 `shiyun-mygo/` 执行：

   ```bash
   gomobile bind -target=ios -prefix Shiyun \
     -o ../ios/Frameworks/ShiyunCore.xcframework ./mobilebridge
   ```

   生成模块 `ShiyunCore`、前缀 `Shiyun` 的静态 XCFramework（Swift 侧调用
   `ShiyunCoreCore`，JSON 与 Go 解析核心交换数据）；
3. `cd ios && xcodegen generate` 生成 `Shiyun.xcodeproj`（`project.yml` 是唯一工程源）；
4. `xcodebuild archive ... CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO`；
5. 将 `Shiyun.app` 放入 `Payload/` 压缩为未签名 IPA。

## 本地开发

```bash
# Go 后端 + 解析核心测试（Windows/Linux/macOS 均可）
cd shiyun-mygo
CGO_ENABLED=0 go test ./...

# 仅 iOS 解析桥编译检查（Windows 上可做纯编译检查）
CGO_ENABLED=0 go build ./mobilebridge
```

Android 端本地构建需要 JDK 17、Android SDK 36、TurboDL 的 Maven 依赖与原生库，
步骤与上游一致，详见 `app/build.gradle.kts` 与工作流。
