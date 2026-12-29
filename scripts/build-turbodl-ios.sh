#!/usr/bin/env bash
# Build TurboDL (full protocol: HTTP/1.1-3, FTP, SFTP, ED2K, Metalink, HLS/DASH,
# BitTorrent) for iOS arm64 device and package it as CTurboDL.xcframework.
#
# Must run on a macOS host with Xcode command line tools. All dependency sources
# are pinned to the versions in TurboDL native/engine/dependencies.lock.json.
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
TURBODL_SRC="${TURBODL_SRC:-$ROOT_DIR/../TurboDL}"
TURBODL_VERSION="${TURBODL_VERSION:-0.8.3-beta.2}"
TD_DEPS_CACHE="${TD_DEPS_CACHE:-$ROOT_DIR/.cache/turbodl-ios}"
OUT_DIR="${OUT_DIR:-$ROOT_DIR/ios/Frameworks}"
IOS_MIN="${IOS_MIN:-15.0}"
JOBS="${JOBS:-$(sysctl -n hw.ncpu 2>/dev/null || echo 4)}"

PREFIX="$TD_DEPS_CACHE/prefix-ios-arm64"
SRC_CACHE="$TD_DEPS_CACHE/src"
DL_CACHE="$TD_DEPS_CACHE/downloads"
BUILD_ROOT="$TD_DEPS_CACHE/build-ios-arm64"

IOS_SDK="$(xcrun --sdk iphoneos --show-sdk-path)"
IOS_CC="$(xcrun --sdk iphoneos --find clang)"
IOS_CXX="$(xcrun --sdk iphoneos --find clang++)"
IOS_AR="/usr/bin/ar"
IOS_RANLIB="/usr/bin/ranlib"
IOS_NM="/usr/bin/nm"
IOS_STRIP="/usr/bin/strip"

mkdir -p "$SRC_CACHE" "$DL_CACHE" "$PREFIX" "$BUILD_ROOT" "$OUT_DIR"

log() { printf '\n==> %s\n' "$*"; }

# iOS 上 curl 使用 LibreSSL 后端，需要 App 内置 CA 根证书包。
CACERT_OUT="$ROOT_DIR/ios/Shiyun/cacert.pem"
if [[ ! -s "$CACERT_OUT" ]]; then
    log "Downloading CA certificate bundle"
    curl -fL --retry 3 --retry-delay 2 "https://curl.se/ca/cacert.pem" -o "$CACERT_OUT.tmp"
    mv "$CACERT_OUT.tmp" "$CACERT_OUT"
fi

fetch() {
    local name="$1" url="$2" sha="$3"
    local archive="$DL_CACHE/$name"
    if [[ ! -f "$archive" ]]; then
        log "Downloading $name"
        local attempt=1
        while ! curl -fL --connect-timeout 30 --retry 3 --retry-delay 2 "$url" -o "$archive.tmp"; do
            rm -f "$archive.tmp"
            if [[ "$attempt" -ge 5 ]]; then
                echo "Failed to download $name after $attempt attempts" >&2
                exit 1
            fi
            sleep $((attempt * 3))
            attempt=$((attempt + 1))
            log "Retrying $name ($attempt/5)"
        done
        mv "$archive.tmp" "$archive"
    fi
    local actual
    actual="$(shasum -a 256 "$archive" | awk '{print $1}')"
    if [[ "$actual" != "$sha" ]]; then
        echo "SHA256 mismatch for $name: expected $sha, got $actual" >&2
        exit 1
    fi
}

extract_tar() {
    local archive="$1" dirname="$2"
    if [[ ! -d "$SRC_CACHE/$dirname" ]]; then
        log "Extracting $archive"
        tar -xf "$DL_CACHE/$archive" -C "$SRC_CACHE"
    fi
    [[ -d "$SRC_CACHE/$dirname" ]] || { echo "Missing extracted $dirname" >&2; exit 1; }
}

cmake_build() {
    local name="$1" source="$2"; shift 2
    local build="$BUILD_ROOT/$name"
    local stamp="$PREFIX/.stamp-$name"
    if [[ -f "$stamp" ]]; then
        log "Using cached $name"
        return 0
    fi
    log "Building $name"
    rm -rf "$build"
    cmake -S "$source" -B "$build" -G "Unix Makefiles" \
        -DCMAKE_SYSTEM_NAME=iOS \
        -DCMAKE_OSX_ARCHITECTURES=arm64 \
        -DCMAKE_OSX_SYSROOT=iphoneos \
        -DCMAKE_OSX_DEPLOYMENT_TARGET="$IOS_MIN" \
        -DCMAKE_BUILD_TYPE=Release \
        -DCMAKE_INSTALL_PREFIX="$PREFIX" \
        -DCMAKE_PREFIX_PATH="$PREFIX" \
        -DCMAKE_FIND_ROOT_PATH="$PREFIX" \
        -DCMAKE_INSTALL_LIBDIR=lib \
        -DOPENSSL_ROOT_DIR="$PREFIX" \
        -DOPENSSL_USE_STATIC_LIBS=ON \
        -DCMAKE_POSITION_INDEPENDENT_CODE=ON \
        -DBUILD_SHARED_LIBS=OFF \
        -DBUILD_TESTING=OFF \
        "$@"
    cmake --build "$build" --target install --parallel "$JOBS"
    touch "$stamp"
}

# ---------------------------------------------------------------------------
# Pinned dependency sources (TurboDL native/engine/dependencies.lock.json)
# ---------------------------------------------------------------------------
fetch libressl-4.4.1.tar.gz \
    "https://ftp.openbsd.org/pub/OpenBSD/LibreSSL/libressl-4.4.1.tar.gz" \
    "290cdf1b53c086255dc302f118b98602a444e9ae6d11e9bfdd8c9b1b60aa3a22"
fetch curl-8.23.0.tar.xz \
    "https://curl.se/download/curl-8.23.0.tar.xz" \
    "8dadd7d2536a314f982ad05a651b713f426bf7d02cc2c76cffb9796f2218e6c5"
fetch nghttp2-1.71.0.tar.xz \
    "https://github.com/nghttp2/nghttp2/releases/download/v1.71.0/nghttp2-1.71.0.tar.xz" \
    "c0f55121d88650e4b9227aec28cebaf664d2417ca60fe70be0f8d38829f52116"
fetch nghttp3-1.19.0.tar.xz \
    "https://github.com/ngtcp2/nghttp3/releases/download/v1.19.0/nghttp3-1.19.0.tar.xz" \
    "228e17f5cc3d4de7bfced9912bd09de30e7f45741cc47503cf88d3fa9209e155"
fetch ngtcp2-1.26.0.tar.xz \
    "https://github.com/ngtcp2/ngtcp2/releases/download/v1.26.0/ngtcp2-1.26.0.tar.xz" \
    "7804aa0fa1c39942ba322a90805824c37231f7675b08d0c3cc4332858a7b085e"
fetch libssh2-1.11.1.tar.xz \
    "https://libssh2.org/download/libssh2-1.11.1.tar.xz" \
    "9954cb54c4f548198a7cbebad248bdc87dd64bd26185708a294b2b50771e3769"
fetch pugixml-1.16.tar.gz \
    "https://github.com/zeux/pugixml/releases/download/v1.16/pugixml-1.16.tar.gz" \
    "4cee1ca4aad395170f4c7a07824f3bdd41f28316c6e1e1090a1425b278ec0b4b"
fetch ffmpeg-9.0.2.tar.xz \
    "https://ffmpeg.org/releases/ffmpeg-9.0.2.tar.xz" \
    "8c3850283eb25fa026482078a04051e0be17347b09ef81a0849bec15a96e002e"
fetch libtorrent-rasterbar-2.1.2.tar.gz \
    "https://github.com/arvidn/libtorrent/releases/download/v2.1.2/libtorrent-rasterbar-2.1.2.tar.gz" \
    "3362546d9cd71b9e49ee6cac7d3f1f914ce9cdb217c86b63d5b22cbed0334dbc"
fetch boost_1_92_0.tar.bz2 \
    "https://archives.boost.io/release/1.92.0/source/boost_1_92_0.tar.bz2" \
    "5c1d40cb8e19adbf740a4ec2da35b3e58f3f5804b1dce44deb53df72193cbc6c"
fetch sqlite-amalgamation-3540100.zip \
    "https://www.sqlite.org/2026/sqlite-amalgamation-3540100.zip" \
    "0a9c8e34352dad46006aa82836d5383bff9dc6bc9ce5a60553c05aa30e6ad1f9"

extract_tar libressl-4.4.1.tar.gz libressl-4.4.1
extract_tar curl-8.23.0.tar.xz curl-8.23.0
extract_tar nghttp2-1.71.0.tar.xz nghttp2-1.71.0
extract_tar nghttp3-1.19.0.tar.xz nghttp3-1.19.0
extract_tar ngtcp2-1.26.0.tar.xz ngtcp2-1.26.0
extract_tar libssh2-1.11.1.tar.xz libssh2-1.11.1
extract_tar pugixml-1.16.tar.gz pugixml-1.16
extract_tar ffmpeg-9.0.2.tar.xz ffmpeg-9.0.2
extract_tar libtorrent-rasterbar-2.1.2.tar.gz libtorrent-rasterbar-2.1.2
extract_tar boost_1_92_0.tar.bz2 boost_1_92_0
if [[ ! -d "$SRC_CACHE/sqlite-amalgamation-3540100" ]]; then
    log "Extracting sqlite amalgamation"
    unzip -q "$DL_CACHE/sqlite-amalgamation-3540100.zip" -d "$SRC_CACHE"
fi

# ---------------------------------------------------------------------------
# Transport + crypto + SSH
# ---------------------------------------------------------------------------
cmake_build libressl "$SRC_CACHE/libressl-4.4.1" \
    -DLIBRESSL_APPS=OFF -DLIBRESSL_TESTS=OFF -DENABLE_ASM=OFF

cmake_build nghttp2 "$SRC_CACHE/nghttp2-1.71.0" \
    -DENABLE_LIB_ONLY=ON -DBUILD_STATIC_LIBS=ON

QUIC_OPTS=(-DENABLE_LIB_ONLY=ON -DENABLE_SHARED_LIB=OFF -DENABLE_STATIC_LIB=ON)
cmake_build nghttp3 "$SRC_CACHE/nghttp3-1.19.0" "${QUIC_OPTS[@]}"
cmake_build ngtcp2 "$SRC_CACHE/ngtcp2-1.26.0" "${QUIC_OPTS[@]}" -DENABLE_OPENSSL=ON

cmake_build libssh2 "$SRC_CACHE/libssh2-1.11.1" \
    -DCRYPTO_BACKEND=OpenSSL -DBUILD_EXAMPLES=OFF -DBUILD_STATIC_LIBS=ON

cmake_build curl "$SRC_CACHE/curl-8.23.0" \
    -DBUILD_CURL_EXE=OFF -DBUILD_STATIC_LIBS=ON -DBUILD_EXAMPLES=OFF \
    -DBUILD_LIBCURL_DOCS=OFF -DBUILD_MISC_DOCS=OFF \
    -DCURL_USE_OPENSSL=ON -DCURL_USE_LIBSSH2=ON \
    -DNGHTTP2_USE_STATIC_LIBS=ON -DNGHTTP3_USE_STATIC_LIBS=ON \
    -DNGTCP2_USE_STATIC_LIBS=ON -DLIBSSH2_USE_STATIC_LIBS=ON \
    -DCURL_USE_PKGCONFIG=OFF -DCURL_USE_CMAKECONFIG=OFF \
    -DUSE_NGHTTP2=ON -DUSE_NGTCP2=ON -DCURL_USE_LIBPSL=OFF \
    -DUSE_LIBIDN2=OFF -DCURL_ZLIB=OFF -DCURL_BROTLI=OFF -DCURL_ZSTD=OFF \
    -DCURL_DISABLE_LDAP=ON -DCURL_DISABLE_LDAPS=ON -DCURL_DISABLE_HTTPSIG=ON

# ---------------------------------------------------------------------------
# FFmpeg (LGPL, network disabled; only the media muxers/demuxers TurboDL uses)
# ---------------------------------------------------------------------------
if [[ ! -f "$PREFIX/lib/libavformat.a" ]]; then
    log "Building FFmpeg (iOS arm64)"
    FF_BUILD="$BUILD_ROOT/ffmpeg"
    rm -rf "$FF_BUILD"
    mkdir -p "$FF_BUILD"
    pushd "$FF_BUILD" >/dev/null
    HOST_CC="/usr/bin/clang"
    TARGET_CFLAGS="-arch arm64 -isysroot $IOS_SDK -miphoneos-version-min=$IOS_MIN -O2"
    TARGET_LDFLAGS="-arch arm64 -isysroot $IOS_SDK -miphoneos-version-min=$IOS_MIN"
    "$SRC_CACHE/ffmpeg-9.0.2/configure" \
        --prefix="$PREFIX" \
        --host-cc="$HOST_CC" \
        --cc="$IOS_CC" --cxx="$IOS_CXX" --ar="$IOS_AR" --ranlib="$IOS_RANLIB" --nm="$IOS_NM" --strip="$IOS_STRIP" \
        --extra-cflags="$TARGET_CFLAGS" --extra-ldflags="$TARGET_LDFLAGS" \
        --enable-cross-compile --target-os=darwin --arch=arm64 --cpu=armv8-a \
        --disable-shared --enable-static --disable-everything --disable-autodetect --disable-network \
        --disable-programs --disable-doc --disable-debug --disable-asm --disable-x86asm \
        --disable-gpl --disable-nonfree --disable-openssl --disable-libxcb \
        --disable-avdevice --disable-avfilter --disable-swresample --disable-swscale \
        --enable-small \
        --enable-demuxer=mov,mpegts,aac,h264,hevc \
        --enable-muxer=mp4,mov,mpegts,adts \
        --enable-protocol=file \
        --enable-parser=aac,h264,hevc \
        --enable-encoder=aac,mpeg4 --enable-decoder=aac,mpeg4 \
        --enable-bsf=aac_adtstoasc,extract_extradata,h264_mp4toannexb,hevc_mp4toannexb
    make -j"$JOBS"
    make install
    popd >/dev/null
fi

for f in libavformat.a libavcodec.a libavutil.a libcurl.a libssl.a libcrypto.a \
         libnghttp2.a libnghttp3.a libngtcp2.a libssh2.a; do
    [[ -f "$PREFIX/lib/$f" ]] || { echo "Missing dependency library: $PREFIX/lib/$f" >&2; exit 1; }
done

# ---------------------------------------------------------------------------
# TurboDL engine (static on iOS)
# ---------------------------------------------------------------------------
log "Preparing TurboDL engine source ($TURBODL_VERSION)"
ENGINE_SRC="$TD_DEPS_CACHE/engine-src"
rm -rf "$ENGINE_SRC"
mkdir -p "$ENGINE_SRC"
cp -R "$TURBODL_SRC/native/engine/." "$ENGINE_SRC/"

ENGINE_READY="$TD_DEPS_CACHE/engine-ready"
ENGINE_FINGERPRINT="${TURBODL_VERSION}-${TD_ENGINE_CACHE_REV:-1}"
ENGINE_BUILD="$TD_DEPS_CACHE/build-ios-arm64/engine"
MERGED_DIR="$TD_DEPS_CACHE/merged"
MERGED_LIB="$MERGED_DIR/libCTurboDL.a"

python3 - "$ENGINE_SRC/CMakeLists.txt" <<'PY'
import re
import sys

path = sys.argv[1]
text = open(path, "r", encoding="utf-8").read()

pattern = re.compile(r"^add_library\(turbodl_engine SHARED ([^\n]*)\)\n", re.M)
match = pattern.search(text)
if not match:
    raise SystemExit("TurboDL CMakeLists: add_library(turbodl_engine SHARED ...) not found")
sources = match.group(1)
replacement = (
    'if(CMAKE_SYSTEM_NAME STREQUAL "iOS")\n'
    f'  add_library(turbodl_engine STATIC {sources})\n'
    'else()\n'
    f'  add_library(turbodl_engine SHARED {sources})\n'
    'endif()\n'
)
text = text[:match.start()] + replacement + text[match.end():]
text, replaced = re.subn(
    r"if\(APPLE\)(\n[ \t]+target_link_options\(turbodl_engine PRIVATE -Wl,-dead_strip\))",
    r'if(APPLE AND NOT CMAKE_SYSTEM_NAME STREQUAL "iOS")\1',
    text,
)
if replaced != 1:
    raise SystemExit("TurboDL CMakeLists: APPLE dead_strip option not found")
open(path, "w", encoding="utf-8").write(text)
PY

# Shiyun fork patch: recover the rate-limit concurrency ceiling over time
# without pause/resume (fork commit e3cbd95, ported to upstream v0.8.3-beta.2).
log "Applying Shiyun rate-limit recovery patch"
( cd "$ENGINE_SRC" && patch -p1 -N < "$ROOT_DIR/scripts/patches/turbodl-rate-limit-recovery.patch" )

if [[ -f "$ENGINE_READY" && "$(cat "$ENGINE_READY")" == "$ENGINE_FINGERPRINT" && -f "$MERGED_LIB" ]]; then
    log "Using cached TurboDL engine ($ENGINE_FINGERPRINT)"
else
rm -rf "$ENGINE_BUILD" "$MERGED_DIR"
log "Building TurboDL engine (full protocol, iOS arm64)"
cmake -S "$ENGINE_SRC" -B "$ENGINE_BUILD" -G "Unix Makefiles" \
    -DCMAKE_SYSTEM_NAME=iOS \
    -DCMAKE_OSX_ARCHITECTURES=arm64 \
    -DCMAKE_OSX_SYSROOT=iphoneos \
    -DCMAKE_OSX_DEPLOYMENT_TARGET="$IOS_MIN" \
    -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_PREFIX_PATH="$PREFIX" \
    -DCMAKE_FIND_ROOT_PATH="$PREFIX" \
    -DCMAKE_FIND_ROOT_PATH_MODE_PACKAGE=ONLY \
    -DTD_CURL_ROOT="$PREFIX" \
    -DTD_CRYPTO_ROOT="$PREFIX" \
    -DOPENSSL_ROOT_DIR="$PREFIX" \
    -DOPENSSL_USE_STATIC_LIBS=ON \
    -DCURL_USE_STATIC_LIBS=ON \
    -DTD_SQLITE_SOURCE="$SRC_CACHE/sqlite-amalgamation-3540100" \
    -DTD_PUGIXML_SOURCE="$SRC_CACHE/pugixml-1.16" \
    -DTD_FFMPEG_ROOT="$PREFIX" \
    -DTD_ENABLE_MEDIA=ON \
    -DTD_LIBTORRENT_SOURCE="$SRC_CACHE/libtorrent-rasterbar-2.1.2" \
    -DTD_BOOST_ROOT="$SRC_CACHE/boost_1_92_0" \
    -DTD_ENABLE_BITTORRENT=ON \
    -DTD_STATIC_BITTORRENT=ON \
    -DTD_REQUIRE_FULL_TRANSPORT=ON \
    -DTD_BUILD_CLI=OFF \
    -DTD_BUILD_JNI=OFF \
    -DBUILD_TESTING=OFF

cmake --build "$ENGINE_BUILD" --target turbodl_engine --parallel "$JOBS"

ENGINE_LIB="$ENGINE_BUILD/libturbodl_engine.a"
[[ -f "$ENGINE_LIB" ]] || { echo "Missing engine archive: $ENGINE_LIB" >&2; exit 1; }

# ---------------------------------------------------------------------------
# Merge all static archives into one library and package XCFramework
# ---------------------------------------------------------------------------
LIBS=(
    "$ENGINE_LIB"
    "$PREFIX/lib/libcurl.a"
    "$PREFIX/lib/libssl.a"
    "$PREFIX/lib/libcrypto.a"
    "$PREFIX/lib/libnghttp2.a"
    "$PREFIX/lib/libnghttp3.a"
    "$PREFIX/lib/libngtcp2.a"
    "$PREFIX/lib/libssh2.a"
    "$PREFIX/lib/libavformat.a"
    "$PREFIX/lib/libavcodec.a"
    "$PREFIX/lib/libavutil.a"
)
for crypto in libngtcp2_crypto_libressl.a libngtcp2_crypto_openssl.a; do
    if [[ -f "$PREFIX/lib/$crypto" ]]; then
        LIBS+=("$PREFIX/lib/$crypto")
        break
    fi
done
TORRENT_LIB="$(find "$ENGINE_BUILD" -name 'libtorrent-rasterbar.a' -print -quit)"
[[ -n "$TORRENT_LIB" ]] || { echo "Missing libtorrent-rasterbar.a in $ENGINE_BUILD" >&2; exit 1; }
LIBS+=("$TORRENT_LIB")

log "Merging static libraries into libCTurboDL.a"
mkdir -p "$MERGED_DIR"
/usr/bin/libtool -static -o "$MERGED_LIB" "${LIBS[@]}"
printf '%s\n' "$ENGINE_FINGERPRINT" > "$ENGINE_READY"
fi

HEADERS_DIR="$BUILD_ROOT/xcfw-headers"
rm -rf "$HEADERS_DIR"
mkdir -p "$HEADERS_DIR/turbodl"
cp "$ENGINE_SRC/include/turbodl/engine.h" "$HEADERS_DIR/turbodl/engine.h"
cat > "$HEADERS_DIR/module.modulemap" <<'EOF'
module CTurboDL {
  header "turbodl/engine.h"
  export *
}
EOF

XCFRAMEWORK="$OUT_DIR/CTurboDL.xcframework"
rm -rf "$XCFRAMEWORK"
log "Creating $XCFRAMEWORK"
xcodebuild -create-xcframework \
    -library "$MERGED_LIB" \
    -headers "$HEADERS_DIR" \
    -output "$XCFRAMEWORK"

log "TurboDL iOS framework ready: $XCFRAMEWORK"
ls -lh "$MERGED_LIB"
