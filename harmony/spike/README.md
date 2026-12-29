# M1 Spike：Go 解析核心的 HarmonyOS 编译验证

> 验证日期：2026-12-25　｜　范围：只做编译与产物检查，不改现有 `shiyun-mygo` / Android / iOS / Windows 代码。

## 结论

**编译链路通过**：在 Windows 上使用补丁版 Go 1.27.3（`GOOS=openharmony`）和 OpenHarmony native SDK，能够把 `shiyun-mygo/mobilebridge` 背后的完整 Go 解析核交叉编译成 OpenHarmony arm64 产物，并进一步封装为可被 ArkTS 加载的 NAPI 模块：

| 产物 | 类型 | 大小 | 依赖（NEEDED） | 说明 |
|---|---|---|---|---|
| `ohos-probe` | ELF64 AArch64 EXEC | 6.3 MB | 无（静态） | 纯 Go (`CGO_ENABLED=0`) 探针，直接链接 `mobilebridge` |
| `libshiyun_core.so` | ELF64 AArch64 DYN | 15 MB | `libc.so` | Go 解析核 c-shared 库，导出 `ShiyunProviders` / `ShiyunResolve` / `ShiyunFree` |
| `libshiyun_napi.so` | ELF64 AArch64 DYN | 19 KB | `libshiyun_core.so`、`libace_napi.z.so`、`libc.so` | NAPI 包装层（`-static-libstdc++`，不依赖 `libc++_shared.so`），导出模块注册构造器 `RegisterShiyunCoreModule` |

同一份探针代码在 Windows 主机上运行输出 `providers=26`（首个为 `quark`），说明 spike 包装层确实调到了完整解析核。

**尚未验证**（需要真机/模拟器）：`.so` 在 HarmonyOS NEXT 上的实际加载与 NAPI 调用、Go 运行时的网络/DNS/TLS/文件行为、HAP 打包与签名、后台保活。编译通过不等于运行时已验证。

## 工具链与版本

- **Go**：上游 Go 1.27 没有 `ohos/openharmony` 目标，使用社区补丁工具链 [openharmony-command-package/go-patch](https://github.com/openharmony-command-package/go-patch) 的 `v1.27.3` release：
  - 下载：`go1.27.3.windows-amd64.zip`
  - SHA-256：`5410c1325a9efd152725031a9f56040a9d9c85f2d250b80a06a9eb786875e883`
  - 打过补丁后 `go tool dist list` 出现 `openharmony/arm64`、`openharmony/arm`、`openharmony/amd64`；`runtime.GOOS` 仍为 `linux`，另提供 `runtime.IsOpenharmony`。
- **SDK**：OpenHarmony `7.0-Release` 的 `ohos-sdk-windows_linux-public.tar.gz`，其中 Windows native SDK 为 **26.0.0.38-Beta（API 26）**。
  - 注：go-patch 的 manifest 记录其验证版本为 `26.0.0.105`（API 26）；本次公共 7.0-Release 包里是 `26.0.0.38-Beta`，编译/链接均通过，但正式接入建议换用 `26.0.0.105` 再跑一遍。
  - 本地产物校验：`gzip -t` 与 zip CRC 均通过（华为镜像上的 `.sha256` 与下载文件不一致，像是镜像校验文件未同步，使用时留意）。
- **宿主**：Windows 11 + Git Bash；未安装 DevEco Studio / HarmonyOS SDK（仅用解压出的 native SDK）。

## 复现

```bash
export GO_OHOS_ROOT="E:/tmp/ohos-spike/go-ohos/go"           # 补丁版 Go 1.27.3 根目录
export OHOS_NDK_HOME="E:/tmp/ohos-spike/sdk/native-root/native" # OpenHarmony native SDK
bash harmony/spike/build-ohos-core.sh
```

脚本会依次：

1. `CGO_ENABLED=0 go build ./cmd/ohos-probe`（纯 Go 交叉编译）
2. `CGO_ENABLED=1 go build -buildmode=c-shared ./cmd/ohos-bridge`（生成 `libshiyun_core.so` + `.h`）
3. 用 NDK `clang++` 编译 `napi/shiyun_napi.cpp`，链接 `libshiyun_core.so` 与 `libace_napi.z.so`，输出 `libshiyun_napi.so`
4. 用 NDK `llvm-readelf` / `llvm-nm` 打印 ELF 头、NEEDED 与导出符号

产物输出到 `harmony/spike/out/`（已加入 `harmony/.gitignore`，不进仓库）。

## 代码说明

- `ohosbuild/go.mod`：独立 Go 模块，仅用 `replace` 指向 `../../../shiyun-mygo`，不修改 `shiyun-mygo/go.mod`。
- `ohosbuild/cmd/ohos-probe/main.go`：纯 Go 探针，调用 `core.NewCore().Providers()`。
- `ohosbuild/cmd/ohos-bridge/main.go`：c-shared 导出，参数/返回与 iOS `mobilebridge` 一致（JSON 字符串）；错误返回 `{"error":"..."}`。
- `ohosbuild/napi/shiyun_napi.cpp`：NAPI 模块 `shiyun_core`，暴露 `providers()` 与 `resolve(text, manualPwd, cookiesJson)`。
- `build-ohos-core.sh`：一键复跑与校验。

## 接入 entry 状态

> 2026-12-25 已接入：`libshiyun_core.so` + `libshiyun_napi.so` 已放入 `entry/libs/arm64-v8a/`，NAPI 新增 `listShareDir` / `resolveDownloadLink`，ArkTS `NativeCore` 已默认启用（详见主 README）。以下为原始接入清单，留作记录。

## 接入 entry 的下一步（M1）

1. 将 `libshiyun_core.so`、`libshiyun_napi.so` 放入 `entry/libs/arm64-v8a/`。
2. 在 `harmony/entry` 中新增 `NativeCore` 实现 `CoreApi`：`import shiyun from 'libshiyun_napi.so'`，把 `providers` / `resolve` 的 JSON 映射到现有 `Models.ets`，再通过 `setCoreApi(new NativeCore())` 切换（`CoreBridge.ets` 已预留）。
3. 真机验证：应用沙盒内 Go 运行时加载、HTTPS 请求与 DNS、超时/取消、线程与信号、内存与 `dlopen` 释放；确认是否需要 `libc++_shared.so`（当前已静态链接，不需要）。
4. 性能与包体：评估去掉调试符号/裁剪（当前 `libshiyun_core.so` 约 15 MB）与启动耗时。
5. 若设备验证发现 musl/内核兼容问题，再评估 `ADAPTATION.md` 中的备选方案 B。

## 相关验证

- curl 编译到鸿蒙的评估（含 HTTPS/mbedTLS）：[curl/README.md](curl/README.md)、[curl/build-curl-ohos.sh](curl/build-curl-ohos.sh)
