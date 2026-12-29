# Spike：curl 编译到 HarmonyOS 验证

> 验证日期：2026-12-25　｜　范围：只验证 curl 本身能否用 OpenHarmony NDK 交叉编译，**未修改 curl 源码，也未改动仓库现有代码**。

## 结论

**可以，而且很顺**：curl **8.23.0**（与 TurboDL `dependencies.lock.json` 锁定版本一致）使用 OpenHarmony 官方 CMake 工具链（`ohos.toolchain.cmake`，NDK 26.0.0.38-Beta，API 26）**无需改动源码**即可编译出 AArch64 的 `libcurl.so` 和 `curl` 命令行程序；分别用「无 TLS」和「mbedTLS 3.6.8 提供 HTTPS」两种配置都编译通过。

| 配置 | 产物 | 大小 | ELF / NEEDED | 功能 |
|---|---|---|---|---|
| 无 TLS（基线） | `libcurl.so.4.8.0` | 855 KB | ELF64 AArch64 DYN；`libz.so`、`libc.so` | HTTP/1.1、FTP、FILE、IPv6、AsynchDNS、zlib 等 |
| 无 TLS（基线） | `curl` CLI | 344 KB | ELF64 AArch64 | 同上 |
| mbedTLS 3.6.8（HTTPS） | `libcurl.so.4.8.0` | 2.0 MB | ELF64 AArch64 DYN；`libz.so`、`libc.so`（mbedTLS 静态链接，无额外依赖） | 上述协议 + HTTPS/FTPS/IMAPS 等 SSL 功能 |

- `libcurl.so` 导出 `curl_easy_init` / `curl_easy_perform` / `curl_easy_setopt` / `curl_version`，可直接给 NAPI/原生引擎链接。
- 两种配置的 `libcurl.so` 的 `NEEDED` 都只有 **`libz.so` 和 `libc.so`**（系统库），没有 glibc 或未打包依赖；`mbedtls_*` 已静态编入，运行时无额外 `.so`。
- 编译耗时参考（8 线程）：无 TLS 版 configure 45 s + build 16 s；mbedTLS 版 mbedTLS 9 s + curl configure 51 s + build 12 s。

## 注意事项与未验证项

1. **TLS 后端不是 TurboDL 的 LibreSSL**：TurboDL 锁的是 LibreSSL 4.4.1。本机是 Windows Git Bash，LibreSSL 的 autotools `configure` 因为环境里的 `expr`/`sed`/`grep` 行为异常而失败，OpenSSL 的 Perl 也缺模块，所以本次用 mbedTLS 3.6.8 证明 curl HTTPS 路径可编译。**LibreSSL（或 OpenSSL）应放到 Linux 环境/CI 里再过一遍**；curl 对这两种后端本身没有平台门槛。
2. **CA 证书**：`curl_config.h` 里没有默认 `CURL_CA_BUNDLE`/`CURL_CA_PATH`。鸿蒙端需要在应用内打包 `cacert.pem`，通过 `CURLOPT_CAINFO`（或构建时定义 `CURL_CA_BUNDLE`）指定，和 iOS 端做法一致。
3. **`libz.so`**：NDK sysroot 提供了 `libz.so`，但还需真机确认目标系统版本带有该库；如没有，可把 zlib 静态编入或随 HAP 打包。
4. **只验证了编译链接**：`.so` 在 HarmonyOS NEXT 真机/HAP 中的实际加载与 HTTPS 请求（DNS、证书校验、超时）尚未验证；命令行 `curl` 的 ELF interpreter 是 `/lib/ld-musl-aarch64.so.1`，应用内应使用 `libcurl.so` 而不是直接跑 CLI。
5. **TurboDL 的其余依赖未评估**：nghttp2/nghttp3、ngtcp2、libssh2、FFmpeg、libtorrent、Boost headers、SQLite、pugixml 还需要逐个验证；本次只回答了「curl 能不能编到鸿蒙」。
6. NDK 工具链会给 clang 传一个未被使用的 `--gcc-toolchain=...` 参数：curl 只产生警告；mbedTLS 因为开启 `-Werror`，已用 `-Wno-error=unused-command-line-argument` 绕过。

## 复现

```bash
export OHOS_NDK_HOME="E:/tmp/ohos-spike/sdk/native-root/native"
bash harmony/spike/curl/build-curl-ohos.sh
```

脚本会下载并校验：

- curl 8.23.0：`https://curl.se/download/curl-8.23.0.tar.xz`，SHA-256 `8dadd7d2536a314f982ad05a651b713f426bf7d02cc2c76cffb9796f2218e6c5`
- mbedTLS 3.6.8：`https://github.com/Mbed-TLS/mbedtls/releases/download/mbedtls-3.6.8/mbedtls-3.6.8.tar.bz2`，SHA-256 `bc54b818e87f49c0b3281dd85d24adaede0e63b4e822e3fbd49c005a38b9595b`

产物输出到 `harmony/spike/curl/out/curl/`（`libcurl.so` + `curl`，已被 `harmony/.gitignore` 忽略）。

## 对 TurboDL 评估的影响

- curl 这一层从「未知」变成「确定可行」，且不需要改 curl 源码；之前「最小 HTTP 版约 1–2 周」的估算里，curl 编译的风险可以下调。
- 剩下的主要不确定项是：LibreSSL 在 Linux 环境交叉编译、`libz` 运行时可用性、以及后续 FFmpeg/libtorrent 等更重的依赖。
- 如果只做最短路径的 HTTP/HTTPS 下载能力，可以先用 curl + mbedTLS（或 Linux CI 上编出的 LibreSSL）把 curl 跑通，不需要等完整 TurboDL 全协议栈。
