#!/usr/bin/env bash
# 复跑「curl（+ mbedTLS）→ HarmonyOS / OpenHarmony arm64」编译验证。
#
# 前置：OpenHarmony native SDK（含 build/cmake/ohos.toolchain.cmake 与 build-tools/cmake）
#   export OHOS_NDK_HOME=E:/path/to/openharmony/native
#
# 可选环境变量：
#   OUT_DIR   产物与工作目录根（默认 harmony/spike/curl/out，已被 harmony/.gitignore 忽略）
#   JOBS      并行编译线程数（默认 8）
#
# 说明：curl 与 mbedTLS 均从官方地址下载并校验 SHA-256；不修改 curl 源码。
set -euo pipefail

: "${OHOS_NDK_HOME:?请设置 OHOS_NDK_HOME 指向 OpenHarmony native SDK 目录}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OUT_DIR="${OUT_DIR:-$SCRIPT_DIR/out}"
mkdir -p "$OUT_DIR"
OUT_DIR="$(cd "$OUT_DIR" && pwd)"
WORK_DIR="$OUT_DIR/work"
SRC_DIR="$WORK_DIR/src"
DL_DIR="$WORK_DIR/downloads"
PREFIX="$WORK_DIR/prefix"
JOBS="${JOBS:-8}"

CURL_VERSION="8.23.0"
CURL_SHA256="8dadd7d2536a314f982ad05a651b713f426bf7d02cc2c76cffb9796f2218e6c5"
CURL_URL="https://curl.se/download/curl-${CURL_VERSION}.tar.xz"
MBEDTLS_VERSION="3.6.8"
MBEDTLS_SHA256="bc54b818e87f49c0b3281dd85d24adaede0e63b4e822e3fbd49c005a38b9595b"
MBEDTLS_URL="https://github.com/Mbed-TLS/mbedtls/releases/download/mbedtls-${MBEDTLS_VERSION}/mbedtls-${MBEDTLS_VERSION}.tar.bz2"

case "$(uname -s)" in
  MINGW*|MSYS*|CYGWIN*) EXE=".exe" ;;
  *) EXE="" ;;
esac
CMAKE="$OHOS_NDK_HOME/build-tools/cmake/bin/cmake$EXE"
NINJA="$OHOS_NDK_HOME/build-tools/cmake/bin/ninja$EXE"
TOOLCHAIN="$OHOS_NDK_HOME/build/cmake/ohos.toolchain.cmake"
READELF="$OHOS_NDK_HOME/llvm/bin/llvm-readelf$EXE"
NM="$OHOS_NDK_HOME/llvm/bin/llvm-nm$EXE"

for tool in "$CMAKE" "$NINJA" "$TOOLCHAIN" "$READELF" "$NM"; do
  [ -e "$tool" ] || { echo "缺少文件: $tool" >&2; exit 1; }
done

mkdir -p "$SRC_DIR" "$DL_DIR" "$PREFIX"

verify_sha() {
  local file="$1" sha="$2"
  local actual
  # 不用 sha256sum -c（在部分 Git Bash 里对带路径/标准输入的行为不一致），直接比较摘要。
  actual="$(sha256sum "$file" | cut -d' ' -f1)"
  if [ "$actual" != "$sha" ]; then
    echo "SHA-256 不匹配: $file (期望 $sha, 实际 $actual)" >&2
    return 1
  fi
}

fetch() {
  local name="$1" url="$2" sha="$3"
  local file="$DL_DIR/$name"
  if [ ! -f "$file" ]; then
    echo "==> 下载 $name"
    curl -fL --retry 3 -o "$file.tmp" "$url"
    mv "$file.tmp" "$file"
  fi
  verify_sha "$file" "$sha"
}

fetch "curl-${CURL_VERSION}.tar.xz" "$CURL_URL" "$CURL_SHA256"
fetch "mbedtls-${MBEDTLS_VERSION}.tar.bz2" "$MBEDTLS_URL" "$MBEDTLS_SHA256"

[ -d "$SRC_DIR/curl-${CURL_VERSION}" ] || tar -xf "$DL_DIR/curl-${CURL_VERSION}.tar.xz" -C "$SRC_DIR"
[ -d "$SRC_DIR/mbedtls-${MBEDTLS_VERSION}" ] || tar -xf "$DL_DIR/mbedtls-${MBEDTLS_VERSION}.tar.bz2" -C "$SRC_DIR"

echo "==> 1/3 交叉编译 mbedTLS ${MBEDTLS_VERSION}（静态）"
"$CMAKE" -S "$SRC_DIR/mbedtls-${MBEDTLS_VERSION}" -B "$WORK_DIR/build-mbedtls" -G Ninja \
  -DCMAKE_MAKE_PROGRAM="$NINJA" \
  -DCMAKE_TOOLCHAIN_FILE="$TOOLCHAIN" \
  -DOHOS_ARCH=arm64-v8a \
  -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_C_FLAGS="-Wno-error=unused-command-line-argument" \
  -DENABLE_TESTING=OFF \
  -DENABLE_PROGRAMS=OFF \
  -DUSE_SHARED_MBEDTLS_LIBRARY=OFF \
  -DUSE_STATIC_MBEDTLS_LIBRARY=ON \
  -DCMAKE_INSTALL_PREFIX="$PREFIX/mbedtls" > "$OUT_DIR/configure-mbedtls.log" 2>&1
"$CMAKE" --build "$WORK_DIR/build-mbedtls" --parallel "$JOBS" > "$OUT_DIR/build-mbedtls.log" 2>&1
"$CMAKE" --install "$WORK_DIR/build-mbedtls" > "$OUT_DIR/install-mbedtls.log" 2>&1

echo "==> 2/3 交叉编译 curl ${CURL_VERSION}（libcurl.so + CLI，HTTPS/mbedTLS）"
"$CMAKE" -S "$SRC_DIR/curl-${CURL_VERSION}" -B "$WORK_DIR/build-curl" -G Ninja \
  -DCMAKE_MAKE_PROGRAM="$NINJA" \
  -DCMAKE_TOOLCHAIN_FILE="$TOOLCHAIN" \
  -DOHOS_ARCH=arm64-v8a \
  -DCMAKE_BUILD_TYPE=Release \
  -DBUILD_SHARED_LIBS=ON \
  -DBUILD_CURL_EXE=ON \
  -DBUILD_TESTING=OFF \
  -DCURL_ENABLE_SSL=ON \
  -DCURL_USE_OPENSSL=OFF \
  -DCURL_USE_MBEDTLS=ON \
  -DMBEDTLS_INCLUDE_DIR="$PREFIX/mbedtls/include" \
  -DMBEDTLS_LIBRARY="$PREFIX/mbedtls/lib/libmbedtls.a" \
  -DMBEDX509_LIBRARY="$PREFIX/mbedtls/lib/libmbedx509.a" \
  -DMBEDCRYPTO_LIBRARY="$PREFIX/mbedtls/lib/libmbedcrypto.a" \
  -DMBEDTLS_USE_STATIC_LIBS=ON \
  -DCURL_USE_LIBPSL=OFF \
  -DCURL_DISABLE_LDAP=ON \
  -DCURL_DISABLE_LDAPS=ON \
  -DCURL_BROTLI=OFF \
  -DCURL_ZSTD=OFF \
  -DUSE_LIBIDN2=OFF \
  -DCURL_USE_LIBSSH2=OFF \
  -DUSE_NGHTTP2=OFF \
  -DUSE_QUICHE=OFF > "$OUT_DIR/configure-curl.log" 2>&1
"$CMAKE" --build "$WORK_DIR/build-curl" --parallel "$JOBS" > "$OUT_DIR/build-curl.log" 2>&1

echo "==> 3/3 收集并校验产物"
mkdir -p "$OUT_DIR/curl"
LIBCURL_REAL="$(ls "$WORK_DIR/build-curl/lib"/libcurl.so.*.*.* | head -1)"
cp "$LIBCURL_REAL" "$OUT_DIR/curl/libcurl.so"
cp "$WORK_DIR/build-curl/src/curl" "$OUT_DIR/curl/curl"

for f in "$OUT_DIR/curl/libcurl.so" "$OUT_DIR/curl/curl"; do
  echo "-- $(basename "$f")"
  "$READELF" -h "$f" | grep -E "Class:|Type:|Machine:" | sed 's/^/   /'
  "$READELF" -d "$f" | grep -E "NEEDED|SONAME" | sed 's/^/   /' || true
done
echo "-- 导出符号"
"$NM" -D --defined-only "$OUT_DIR/curl/libcurl.so" | grep -E " T curl_(easy_init|easy_perform|easy_setopt|version)$" | sed 's/^/   /'
echo "完成：$OUT_DIR/curl"
