# third_party/TurboDL — 拾云自持的 TurboDL 复刻副本

`TurboDL/` 是本仓自持的一份 TurboDL 源码副本（上游 `https://github.com/KissMeml/TurboDL`，MIT 许可，保留 `TurboDL/LICENSE` 与全部上游版权声明）。

- 基线：上游 `main` 提交 `e3cbd95`（README 标注维护版本 0.7.1）。
- 复刻时间：2026-12-26，复制时保留工作区未提交的两处 OHOS NDK 15 兼容补丁：
  - `native/engine/src/fast_http.cpp`：`std::make_unique_for_overwrite<char[]>` → `std::make_unique<char[]>`
  - `native/engine/src/reactor.cpp`：同上（OHOS libc++ 15 尚无 `make_unique_for_overwrite`）
- 为什么复刻：HarmonyOS 端的下载引擎（`libturbodl_engine.so`，经 `shiyun_download_napi.cpp` 调用）由我们自己做主，官方/上游如果不支持鸿蒙或某项能力（512 线程、高并发缓冲、新特性），直接在本副本上改并重编，不再依赖仓外目录 `/e/tmp/ohos-spike/TurboDL`。

## 与 Harmony 端相关的入口

| 位置 | 说明 |
|---|---|
| `TurboDL/native/engine/` | C++20 下载引擎源码（产出 `libturbodl_engine.so`） |
| `TurboDL/native/engine/include/turbodl/engine.h` | C ABI 头文件，NAPI 桥接直接引用 |
| `TurboDL/turbodl-native/` | 官方 Android JNI 桥接与 Kotlin NativeTransferClient（参数对齐参考） |
| `TurboDL/turbodl-core/` | 官方纯 JVM/Kotlin 引擎（Android 正式版默认引擎） |

Harmony 侧桥接与调用点：
- `harmony/entry/src/main/cpp/shiyun_download_napi.cpp`
- `harmony/entry/src/main/ets/service/TurboDownloadEngine.ets`
- `harmony/entry/src/main/ets/service/DownloadService.ets`

OHOS 编译步骤见 `harmony/spike/engine/README.md`（LibreSSL → curl → TurboDL engine → NAPI）。
