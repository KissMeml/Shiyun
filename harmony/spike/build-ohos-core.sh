#!/usr/bin/env bash
# 复跑「Go 解析核心 → HarmonyOS (OpenHarmony arm64)」编译验证。
#
# 前置：
#   1. 补丁版 Go 1.27.3（支持 GOOS=openharmony）：
#      https://github.com/openharmony-command-package/go-patch/releases/tag/v1.27.3
#      export GO_OHOS_ROOT=/path/to/go1.27.3-toolchain/go
#   2. OpenHarmony native SDK（含 llvm/ 与 sysroot/）：
#      export OHOS_NDK_HOME=/path/to/openharmony/native
#
# 产物输出到 $OUT_DIR（默认 harmony/spike/out，已被 harmony/.gitignore 忽略）。
set -euo pipefail

: "${GO_OHOS_ROOT:?请设置 GO_OHOS_ROOT 指向补丁版 Go 1.27.3 的 go 目录}"
: "${OHOS_NDK_HOME:?请设置 OHOS_NDK_HOME 指向 OpenHarmony native SDK 目录}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BUILD_DIR="$SCRIPT_DIR/ohosbuild"
OUT_DIR="${OUT_DIR:-$SCRIPT_DIR/out}"
GO_BIN="$GO_OHOS_ROOT/bin"

export GOROOT="$GO_OHOS_ROOT"
export PATH="$GO_BIN:$PATH"
export GOTOOLCHAIN=local
export GOOS=openharmony
export GOARCH=arm64

mkdir -p "$OUT_DIR"
OUT_DIR="$(cd "$OUT_DIR" && pwd)"
cd "$BUILD_DIR"

echo "== 1/3 纯 Go 探针（CGO_ENABLED=0） =="
CGO_ENABLED=0 go build -o "$OUT_DIR/ohos-probe" ./cmd/ohos-probe

echo "== 2/3 Go 核心 c-shared（CGO_ENABLED=1） =="
case "$(uname -s)" in
  MINGW*|MSYS*|CYGWIN*)
    CC_NAME="cc-arm64.exe"
    CXX_NAME="cxx-arm64.exe"
    AR_NAME="llvm-ar.exe"
    READELF_NAME="llvm-readelf.exe"
    NM_NAME="llvm-nm.exe"
    CLANG="$OHOS_NDK_HOME/llvm/bin/clang++.exe"
    ;;
  *)
    CC_NAME="cc-arm64"
    CXX_NAME="cxx-arm64"
    AR_NAME="llvm-ar"
    READELF_NAME="llvm-readelf"
    NM_NAME="llvm-nm"
    CLANG="$OHOS_NDK_HOME/llvm/bin/clang++"
    ;;
esac

export CC="$GO_OHOS_ROOT/ohos-scripts/$CC_NAME"
export CXX="$GO_OHOS_ROOT/ohos-scripts/$CXX_NAME"
export AR="$OHOS_NDK_HOME/llvm/bin/$AR_NAME"

CGO_ENABLED=1 go build -buildmode=c-shared -o "$OUT_DIR/libshiyun_core.so" ./cmd/ohos-bridge

echo "== 3/3 NAPI 包装层（libshiyun_napi.so） =="
if [ -x "$CLANG" ] || [ -f "$CLANG" ]; then
  "$CLANG" \
    --target=aarch64-linux-ohos \
    --sysroot="$OHOS_NDK_HOME/sysroot" \
    -shared -fPIC -std=c++17 -O2 -static-libstdc++ \
    -I"$OHOS_NDK_HOME/sysroot/usr/include" \
    "$BUILD_DIR/napi/shiyun_napi.cpp" \
    -L"$OUT_DIR" -lshiyun_core \
    -L"$OHOS_NDK_HOME/sysroot/usr/lib/aarch64-linux-ohos" -lace_napi.z \
    -Wl,-rpath,'$ORIGIN' \
    -o "$OUT_DIR/libshiyun_napi.so"
else
  echo "未找到 NDK clang++（$CLANG），跳过 NAPI 包装层"
fi

echo "== 校验产物 =="
READELF="$OHOS_NDK_HOME/llvm/bin/$READELF_NAME"
NM="$OHOS_NDK_HOME/llvm/bin/$NM_NAME"
for f in "$OUT_DIR/ohos-probe" "$OUT_DIR/libshiyun_core.so" "$OUT_DIR/libshiyun_napi.so"; do
  if [ -f "$f" ]; then
    echo "-- $(basename "$f")"
    "$READELF" -h "$f" | grep -E "Class:|Type:|Machine:" | sed 's/^/   /'
    "$READELF" -d "$f" | grep -E "NEEDED|SONAME" | sed 's/^/   /' || true
  fi
done
echo "-- Go 核心导出符号"
"$NM" -D --defined-only "$OUT_DIR/libshiyun_core.so" | grep -E " T Shiyun" | sed 's/^/   /'
echo "完成：$OUT_DIR"
