#!/usr/bin/env bash
# 用 OpenHarmony SDK 26.0.0 + hvigor Command Line Tools 构建拾云 HAP。
#
# 前置环境变量：
#   OHOS_SDK_ROOT   解压好的 SDK 根目录，内部结构为 26.0.0/{ets,js,native,toolchains,previewer}
#   OHOS_CLT_ROOT   解压好的 command-line-tools 目录（含 hvigor/bin/hvigorw.js）
#   NODE_BIN        可选，Node 可执行文件（默认 node）
#   DEVECO_NODE_HOME 可选，Node 根目录
#   STAGE_DIR       可选，ASCII 路径的临时构建目录（默认 /tmp/shiyun-harmony-build）
#   OUT_DIR         可选，产物输出目录（默认 harmony/dist）
#
# 说明：hvigor 6.26 会拒绝含中文的项目路径，所以脚本先把工程复制到 ASCII 临时目录再构建。
set -euo pipefail

: "${OHOS_SDK_ROOT:?请设置 OHOS_SDK_ROOT 指向 SDK 根目录（包含 26.0.0/）}"
: "${OHOS_CLT_ROOT:?请设置 OHOS_CLT_ROOT 指向 command-line-tools 目录}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
NODE_BIN="${NODE_BIN:-node}"
STAGE_DIR="${STAGE_DIR:-/tmp/shiyun-harmony-build}"
OUT_DIR="${OUT_DIR:-$PROJECT_DIR/dist}"
APP_VERSION="1.4.46"

if [ -z "${DEVECO_NODE_HOME:-}" ]; then
  NODE_DIR="$(dirname "$(command -v "$NODE_BIN")")"
  case "$(uname -s)" in
    MINGW*|MSYS*|CYGWIN*) DEVECO_NODE_HOME="$NODE_DIR" ;;
    *) DEVECO_NODE_HOME="$(dirname "$NODE_DIR")" ;;
  esac
fi

rm -rf "$STAGE_DIR"
mkdir -p "$STAGE_DIR"
(
  cd "$PROJECT_DIR"
  tar \
    --exclude='./spike' \
    --exclude='./dist' \
    --exclude='./entry/build' \
    --exclude='./entry/.cxx' \
    --exclude='./.hvigor' \
    --exclude='./oh_modules' \
    --exclude='./local.properties' \
    -cf - .
) | tar -xf - -C "$STAGE_DIR"

echo "sdk.dir=$OHOS_SDK_ROOT" > "$STAGE_DIR/local.properties"
export DEVECO_SDK_HOME="$OHOS_SDK_ROOT"
export OHOS_BASE_SDK_HOME="$OHOS_SDK_ROOT"
export DEVECO_NODE_HOME
export NODE_HOME="$DEVECO_NODE_HOME"

cd "$STAGE_DIR"
"$NODE_BIN" "$OHOS_CLT_ROOT/hvigor/bin/hvigorw.js" assembleHap \
  --mode module -p product=default --no-daemon

HAP="$(find entry/build -name '*.hap' | head -1)"
[ -n "$HAP" ] || { echo "未找到 HAP 产物" >&2; exit 1; }
mkdir -p "$OUT_DIR"
OUT_HAP="$OUT_DIR/Shiyun-${APP_VERSION}-OpenHarmony-arm64-x86_64-unsigned.hap"
cp "$HAP" "$OUT_HAP"
echo "HAP: $OUT_HAP"
