#!/usr/bin/env bash
# Build TurboDL (full protocol: HTTP/1.1-3, FTP, SFTP, ED2K, Metalink, HLS/DASH,
# BitTorrent) for iOS arm64 device and package it as CTurboDL.xcframework.
#
# Thin wrapper: the cross-compilation and XCFramework packaging live in the
# TurboDL fork's native/engine/build-ios.sh. This script keeps the
# Shiyun-specific parts: the cache/output defaults and the in-app CA bundle.
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
TURBODL_SRC="${TURBODL_SRC:-$ROOT_DIR/../TurboDL}"
TD_DEPS_CACHE="${TD_DEPS_CACHE:-$ROOT_DIR/.cache/turbodl-ios}"
OUT_DIR="${OUT_DIR:-$ROOT_DIR/ios/Frameworks}"
IOS_MIN="${IOS_MIN:-15.0}"
BUILD_IOS="$TURBODL_SRC/native/engine/build-ios.sh"

[[ -f "$BUILD_IOS" ]] || {
    echo "Missing $BUILD_IOS; point TURBODL_SRC at the TurboDL fork checkout (KissMeml/TurboDL-Next main)" >&2
    exit 1
}

# iOS 上 curl 使用 LibreSSL 后端，需要 App 内置 CA 根证书包。
CACERT_OUT="$ROOT_DIR/ios/Shiyun/cacert.pem"
if [[ ! -s "$CACERT_OUT" ]]; then
    printf '\n==> Downloading CA certificate bundle\n'
    curl -fL --retry 3 --retry-delay 2 "https://curl.se/ca/cacert.pem" -o "$CACERT_OUT.tmp"
    mv "$CACERT_OUT.tmp" "$CACERT_OUT"
fi

export TD_DEPS_CACHE
export TD_IOS_DEPLOYMENT_TARGET="$IOS_MIN"
exec bash "$BUILD_IOS" "$OUT_DIR"
