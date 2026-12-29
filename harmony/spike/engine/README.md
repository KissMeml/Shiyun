# TurboDL 下载引擎编译到 HarmonyOS（已接入应用）

> 完成日期：2026-12-25　｜　目标：把 TurboDL 的 C++20 下载引擎真正编进鸿蒙应用，而不是只做编译评估。

## 结果

- **引擎已编出并打包进 HAP**：`libturbodl_engine.so`（AArch64，NEEDED 仅 `libz.so`、`libc.so`），HAP 打包时被裁剪/strip 到约 **4.1 MB**（未 strip 约 14 MB）。
- **NAPI 桥接已编出并打包**：`libshiyun_download.so`（约 439 KB stripped），模块名 `shiyun_download`，NEEDED `libturbodl_engine.so`、`libace_napi.z.so`、`libc.so`，RUNPATH `$ORIGIN`。
- **ArkTS 下载服务已切换为 TurboDL 引擎**：`DownloadService.ets` 通过 `TurboDownloadEngine.ets` 调用 NAPI（提交/轮询事件/暂停/恢复/取消/移除），保留系统文件选择器导出。
- **可安装包已构建**：`harmony/dist/Shiyun-1.4.27-OpenHarmony-arm64-unsigned.hap` 与用 OpenHarmony 公共调试材料签名的 `...-signed.hap`（`hap-sign-tool verify-app` 通过）。

本次构建的是**精简引擎**（不含 FFmpeg media 与 libtorrent/BT），已包含的协议/能力：HTTP/HTTPS 多连接分段下载、断点续传（checkpoint 目录）、镜像、SHA-256 校验、ED2K-over-HTTP 校验、Metalink（pugixml）。后续再补 HLS/DASH 与 BT/磁力。

## 编译链与版本

| 组件 | 版本 | 说明 |
|---|---|---|
| TurboDL | commit `e3cbd95`（2026-12-24） | 源码副本现已复刻到 `harmony/third_party/TurboDL/`（见其 README）；仅两行兼容修改：`std::make_unique_for_overwrite` → `std::make_unique`（OHOS NDK 15 的 libc++ 尚无该 C++20 函数） |
| OpenHarmony NDK | 26.0.0.38-Beta（API 26） | 官方 `ohos.toolchain.cmake`，`OHOS_ARCH=arm64-v8a`，`OHOS_STL=c++_static` |
| LibreSSL | 4.4.1 | TurboDL 锁定版本；**一处可选补丁**：`crypto/compat/getprogname_linux.c` 的 `#if` 增加 `defined(__OHOS__)`，改用 musl 提供的 `__progname`（原文件只在 Android 分支这样做，OHOS 上会引用不存在的 glibc `program_invocation_short_name`） |
| curl | 8.23.0 | 静态库 + CMake config，`-DCURL_USE_OPENSSL=ON`（实际识别为 LibreSSL），`Enabled SSL backends: LibreSSL` |
| SQLite amalgamation | 3.54.1 | `TD_SQLITE_SOURCE` |
| pugixml | 1.16 | `TD_PUGIXML_SOURCE`（Metalink 支持） |
| NAPI | OHOS NDK clang++ 15 | 源文件：`harmony/entry/src/main/cpp/shiyun_download_napi.cpp` |

编译主函数（Windows 上通过 BusyBox 的 `sh/make/sed/awk` 跑 autotools，因为 BaoCode Bash 的内置 `sed/grep/awk` 行为异常；Linux 下直接用系统工具即可）：

### 1. LibreSSL（静态）

```bash
# libressl-4.4.1.tar.gz，SHA256 290cdf1b53c086255dc302f118b98602a444e9ae6d11e9bfdd8c9b1b60aa3a22
# 打补丁：crypto/compat/getprogname_linux.c 的 #if 增加 defined(__OHOS__)
CC=<cc-arm64 包装器，--target=aarch64-linux-ohos --sysroot=...> \
AR=<ndk>/llvm/bin/llvm-ar RANLIB=<ndk>/llvm/bin/llvm-ranlib \
  ./configure --host=aarch64-linux-gnu --disable-shared --enable-static \
              --disable-tests --disable-dependency-tracking --with-pic \
              --prefix=<prefix>/libressl
make -j8 && make install
```

### 2. curl（静态 + LibreSSL）

```bash
cmake -S curl-8.23.0 -B build/curl -G Ninja \
  -DCMAKE_TOOLCHAIN_FILE=<ndk>/build/cmake/ohos.toolchain.cmake \
  -DOHOS_ARCH=arm64-v8a -DCMAKE_BUILD_TYPE=Release -DCMAKE_POSITION_INDEPENDENT_CODE=ON \
  -DBUILD_SHARED_LIBS=OFF -DBUILD_STATIC_LIBS=ON -DBUILD_CURL_EXE=OFF -DBUILD_TESTING=OFF \
  -DCURL_ENABLE_SSL=ON -DCURL_USE_OPENSSL=ON -DOPENSSL_USE_STATIC_LIBS=ON \
  -DOPENSSL_ROOT_DIR=<prefix>/libressl -DOPENSSL_INCLUDE_DIR=<prefix>/libressl/include \
  -DOPENSSL_SSL_LIBRARY=<prefix>/libressl/lib/libssl.a \
  -DOPENSSL_CRYPTO_LIBRARY=<prefix>/libressl/lib/libcrypto.a \
  -DCURL_USE_LIBPSL=OFF -DCURL_DISABLE_LDAP=ON -DCURL_DISABLE_LDAPS=ON \
  -DCURL_BROTLI=OFF -DCURL_ZSTD=OFF -DUSE_LIBIDN2=OFF -DCURL_USE_LIBSSH2=OFF \
  -DUSE_NGHTTP2=OFF -DUSE_QUICHE=OFF -DCMAKE_INSTALL_PREFIX=<prefix>/curl
cmake --build build/curl && cmake --install build/curl
```

### 3. TurboDL 引擎（精简）

```bash
cmake -S <TurboDL>/native/engine -B build/turbodl -G Ninja \
  -DCMAKE_TOOLCHAIN_FILE=<ndk>/build/cmake/ohos.toolchain.cmake \
  -DOHOS_ARCH=arm64-v8a -DOHOS_STL=c++_static -DCMAKE_BUILD_TYPE=Release \
  -DTD_BUILD_CLI=OFF -DTD_BUILD_JNI=OFF -DTD_ENABLE_MEDIA=OFF -DTD_ENABLE_BITTORRENT=OFF \
  -DBUILD_TESTING=OFF \
  -DTD_SQLITE_SOURCE=<sqlite-amalgamation-3540100> \
  -DTD_PUGIXML_SOURCE=<pugixml-1.16> \
  -DTD_CURL_ROOT=<prefix>/curl -DTD_CRYPTO_ROOT=<prefix>/libressl \
  -DCMAKE_PREFIX_PATH="<prefix>/curl;<prefix>/libressl" \
  -DCURL_DIR=<prefix>/curl/lib/cmake/CURL \
  -DOPENSSL_ROOT_DIR=<prefix>/libressl -DOPENSSL_USE_STATIC_LIBS=ON \
  -DOPENSSL_INCLUDE_DIR=<prefix>/libressl/include \
  -DOPENSSL_SSL_LIBRARY=<prefix>/libressl/lib/libssl.a \
  -DOPENSSL_CRYPTO_LIBRARY=<prefix>/libressl/lib/libcrypto.a
cmake --build build/turbodl --target turbodl_engine --parallel 8
# 产物：build/turbodl/libturbodl_engine.so
```

### 4. NAPI 包装

```bash
<ndk>/llvm/bin/clang++ --target=aarch64-linux-ohos --sysroot=<ndk>/sysroot \
  -shared -fPIC -std=c++17 -O2 -static-libstdc++ \
  -I<ndk>/sysroot/usr/include -I<TurboDL>/native/engine/include \
  harmony/entry/src/main/cpp/shiyun_download_napi.cpp \
  -L<build/turbodl> -lturbodl_engine \
  -L<ndk>/sysroot/usr/lib/aarch64-linux-ohos -lace_napi.z \
  -Wl,-rpath,'$ORIGIN' -o harmony/entry/libs/arm64-v8a/libshiyun_download.so
```

`libturbodl_engine.so` 复制到 `harmony/entry/libs/arm64-v8a/`，`cacert.pem` 放进 `harmony/entry/src/main/resources/rawfile/`，运行时由 `TurboDownloadEngine` 释放到沙盒并通过 `caBundle` 传给引擎。

## 已暴露给 ArkTS 的 NAPI 方法

`create / destroy / capabilities / networkChanged / setSpeedLimit / setMaxActiveTasks / taskSetSpeedLimit / submit / query / poll / wait / control / forget / replaceSource / transferStats / httpMetrics`

ArkTS 侧详见 `entry/src/main/ets/service/TurboDownloadEngine.ets`，类型声明在 `entry/src/main/cpp/types/libshiyun_download/index.d.ts`。

## x86_64 版本（DevEco 模拟器）

DevEco Studio 本地模拟器为 x86_64（OpenHarmony `OHOS_ARCH=x86_64` / 目标 `x86_64-linux-ohos`），已按同样流程补编：
LibreSSL + curl（`--host=x86_64-linux-gnu` + `x86_64-linux-ohos` CC 包装器）→ TurboDL 引擎（`-DOHOS_ARCH=x86_64 -DOHOS_STL=c++_static`）→ 引擎 NAPI → Go 核心（`GOOS=openharmony GOARCH=amd64`，`cc-amd64.exe`）→ Go NAPI，产物放 `entry/libs/x86_64/`。四个 `.so` 均为 `Advanced Micro Devices X86-64` ELF 共享库，依赖与 arm64 版一致。

## 尚未完成 / 待验证

1. **模拟器已验证，真机未验证**：2026-12-25 在 DevEco 模拟器（Mate 90 Pro，HarmonyOS 7.0.0(26.0.1)，x86_64）上安装多 ABI HAP，Go 解析核识别直链后由 TurboDL 引擎完成 2.9 MB 文件下载并显示 100%。期间修掉两处参数问题：`buffer_budget_bytes` 改为 16 MiB（引擎要求 ≥ 81920），`request_window_bytes` 默认 4 MiB（要求 8192–67108864）。**2026-12-26（1.4.43）更正**：`create(engineDir, 4, 32, 16 MiB)` 的第二个上限参数 `max_total_connections=32` 会把单任务 512 连接截到 32，现已改为 `create(engineDir, 16, 512, 64 MiB)` 并对齐安卓 `NativePreview` 的窗口/UA/`skipFinalHash`/HTTP 版本；手机模拟器实测活动线程 194。真机仍未测。
2. **后台保活**：引擎跑在应用进程内，ArkTS 每 250ms 轮询事件；退到后台后轮询可能停止（引擎线程是否继续取决于系统调度）。需要真机验证，必要时接入系统长时任务/前台通知。
3. **完整协议**：HLS/DASH（FFmpeg）、BT/磁力（libtorrent + Boost）尚未编译接入；CMake 开关为 OFF。
4. **NAPI 能力子集**：未暴露 media/torrent/metalink/ed2k 提交方法，`replaceSource` 仅支持无 headers 的简单换源。
5. **任务持久化**：App 重启后 UI 任务列表不恢复（引擎 checkpoint 仍在 `filesDir/engine`，可后续按 stableKey 重新提交恢复）。
6. **签名**：`harmony/dist` 里签名 HAP 使用 OpenHarmony 公共调试材料，面向真机零售 HarmonyOS NEXT 可能仍需 DevEco/华为证书重新签名。
