#!/usr/bin/env bash
# Build the TurboDL native engine for iOS and package it as CTurboDL.xcframework.
#
# Must run on a macOS host with Xcode command line tools, CMake >= 3.24 and
# python3. Dependency versions, URLs and SHA-256 checksums are read from
# dependencies.lock.json; nothing here downloads unpinned sources.
#
# Usage:
#   native/engine/build-ios.sh [output-dir]
#
#   output-dir  Directory that receives CTurboDL.xcframework
#               (default: native/dist/ios)
#
# Environment:
#   TD_IOS_SLICES            Space-separated slices: device (default), simulator
#   TD_IOS_DEPLOYMENT_TARGET Minimum iOS version (default: 15.0)
#   TD_IOS_SIM_ARCH          Simulator arch, arm64 or x86_64 (default: host arch)
#   TD_DEPS_CACHE            Dependency source/prefix/build cache
#                            (default: <repo>/.cache/ios-deps)
#   JOBS                     Parallel build jobs (default: CPU count)
#
# Output layout:
#   <output-dir>/CTurboDL.xcframework
#     ios-arm64/CTurboDL.framework/... (or ios-arm64_x86_64-simulator for both)
#   with headers turbodl/engine.h and a CTurboDL Clang module map.
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$ROOT_DIR/../.." && pwd)"
LOCK_FILE="$ROOT_DIR/dependencies.lock.json"
OUT_DIR="${1:-$REPO_ROOT/native/dist/ios}"
MIN_IOS="${TD_IOS_DEPLOYMENT_TARGET:-15.0}"
SLICES="${TD_IOS_SLICES:-device}"
JOBS="${JOBS:-$(sysctl -n hw.ncpu 2>/dev/null || echo 4)}"
TD_DEPS_CACHE="${TD_DEPS_CACHE:-$REPO_ROOT/.cache/ios-deps}"
SRC_CACHE="$TD_DEPS_CACHE/src"
DL_CACHE="$TD_DEPS_CACHE/downloads"

log() { printf '\n==> %s\n' "$*"; }
die() { echo "$*" >&2; exit 1; }

[[ "$(uname -s)" == "Darwin" ]] || die "iOS builds require a macOS host with Xcode"
for tool in xcrun xcodebuild cmake python3 shasum unzip; do
    command -v "$tool" >/dev/null 2>&1 || die "Missing required tool: $tool"
done
[[ -x /usr/bin/libtool ]] || die "Missing /usr/bin/libtool (Xcode command line tools)"
[[ -f "$LOCK_FILE" ]] || die "Missing dependency lock file: $LOCK_FILE"

mkdir -p "$SRC_CACHE" "$DL_CACHE" "$OUT_DIR"
# shellcheck disable=SC2086
for slice in $SLICES; do
    case "$slice" in
        device|simulator) ;;
        *) die "Unknown TD_IOS_SLICES entry: $slice (expected device or simulator)" ;;
    esac
done

version="$(sed -n 's/^project(turbodl_engine VERSION \([0-9.]*\).*/\1/p' "$ROOT_DIR/CMakeLists.txt" | head -1)"
version="${version:-unknown}"

# ---------------------------------------------------------------------------
# Pinned dependency sources (dependencies.lock.json)
# ---------------------------------------------------------------------------
fetch() {
    local name="$1" url="$2" sha="$3"
    local archive="$DL_CACHE/$name"
    if [[ ! -f "$archive" ]]; then
        log "Downloading $name"
        curl -fL --retry 3 --retry-delay 2 "$url" -o "$archive.tmp"
        mv "$archive.tmp" "$archive"
    fi
    local actual
    actual="$(shasum -a 256 "$archive" | awk '{print $1}')"
    [[ "$actual" == "$sha" ]] || die "SHA256 mismatch for $name: expected $sha, got $actual"
}

extract_archive() {
    local archive="$1" dirname="$2"
    if [[ -d "$SRC_CACHE/$dirname" ]]; then
        return 0
    fi
    log "Extracting $archive"
    case "$archive" in
        *.zip) unzip -q "$DL_CACHE/$archive" -d "$SRC_CACHE" ;;
        *) tar -xf "$DL_CACHE/$archive" -C "$SRC_CACHE" ;;
    esac
    [[ -d "$SRC_CACHE/$dirname" ]] || die "Missing extracted directory: $SRC_CACHE/$dirname"
}

log "Fetching pinned dependencies (TurboDL $version)"
while IFS=$'\t' read -r dep_name dep_url dep_sha dep_version; do
    [[ -n "$dep_name" ]] || continue
    archive="$(basename "$dep_url")"
    fetch "$archive" "$dep_url" "$dep_sha"
    dirname="$archive"
    dirname="${dirname%.tar.gz}"
    dirname="${dirname%.tar.xz}"
    dirname="${dirname%.tar.bz2}"
    dirname="${dirname%.zip}"
    extract_archive "$archive" "$dirname"
done < <(python3 - "$LOCK_FILE" <<'PY'
import json
import sys

wanted = {
    "libressl", "curl", "nghttp2", "nghttp3", "ngtcp2", "libssh2",
    "pugixml", "ffmpeg", "libtorrent-rasterbar", "boost-headers",
    "sqlite-amalgamation",
}
lock = json.load(open(sys.argv[1], encoding="utf-8"))
for dep in lock["dependencies"]:
    if dep["name"] in wanted:
        print("\t".join([dep["name"], dep["url"], dep["sha256"], dep["version"]]))
PY
)

single_dir() {
    local match
    for match in "$@"; do
        if [[ -d "$match" ]]; then
            printf '%s\n' "$match"
            return 0
        fi
    done
    return 1
}

LIBRESSL_SRC="$(single_dir "$SRC_CACHE"/libressl-*)" || die "Missing extracted LibreSSL source"
CURL_SRC="$(single_dir "$SRC_CACHE"/curl-[0-9]*)" || die "Missing extracted curl source"
NGHTTP2_SRC="$(single_dir "$SRC_CACHE"/nghttp2-*)" || die "Missing extracted nghttp2 source"
NGHTTP3_SRC="$(single_dir "$SRC_CACHE"/nghttp3-*)" || die "Missing extracted nghttp3 source"
NGTCP2_SRC="$(single_dir "$SRC_CACHE"/ngtcp2-*)" || die "Missing extracted ngtcp2 source"
LIBSSH2_SRC="$(single_dir "$SRC_CACHE"/libssh2-*)" || die "Missing extracted libssh2 source"
FFMPEG_SRC="$(single_dir "$SRC_CACHE"/ffmpeg-*)" || die "Missing extracted FFmpeg source"
SQLITE_SRC="$(single_dir "$SRC_CACHE"/sqlite-amalgamation-*)" || die "Missing extracted SQLite source"
PUGIXML_SRC="$(single_dir "$SRC_CACHE"/pugixml-*)" || die "Missing extracted pugixml source"
LIBTORRENT_SRC="$(single_dir "$SRC_CACHE"/libtorrent-rasterbar-*)" || die "Missing extracted libtorrent source"
BOOST_SRC="$(single_dir "$SRC_CACHE"/boost_*)" || die "Missing extracted Boost headers"

# ---------------------------------------------------------------------------
# Per-slice dependency helpers (CMake values are set by build_slice)
# ---------------------------------------------------------------------------
cmake_build() {
    local name="$1" source="$2"
    shift 2
    local build="$BUILD_ROOT/$name"
    local stamp="$PREFIX/.stamp-$name"
    if [[ -f "$stamp" ]]; then
        log "Using cached $name ($SLICE_NAME)"
        return 0
    fi
    log "Building $name ($SLICE_NAME)"
    rm -rf "$build"
    cmake -S "$source" -B "$build" -G "Unix Makefiles" \
        -DCMAKE_SYSTEM_NAME=iOS \
        -DCMAKE_OSX_ARCHITECTURES="$SLICE_ARCH" \
        -DCMAKE_OSX_SYSROOT="$SYSROOT_NAME" \
        -DCMAKE_OSX_DEPLOYMENT_TARGET="$MIN_IOS" \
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

build_slice() {
    SLICE_NAME="$1"
    case "$SLICE_NAME" in
        device)
            SYSROOT_NAME=iphoneos
            SLICE_ARCH=arm64
            MIN_FLAG="-miphoneos-version-min=$MIN_IOS"
            ;;
        simulator)
            SYSROOT_NAME=iphonesimulator
            SLICE_ARCH="${TD_IOS_SIM_ARCH:-$(uname -m)}"
            [[ "$SLICE_ARCH" == "arm64" || "$SLICE_ARCH" == "x86_64" ]] || \
                die "Unsupported simulator arch: $SLICE_ARCH (expected arm64 or x86_64)"
            MIN_FLAG="-mios-simulator-version-min=$MIN_IOS"
            ;;
        *) die "Unknown slice: $SLICE_NAME" ;;
    esac

    local slice_root="$TD_DEPS_CACHE/slices/$SLICE_NAME-$SLICE_ARCH"
    PREFIX="$slice_root/prefix"
    BUILD_ROOT="$slice_root/build"
    ENGINE_BUILD="$slice_root/engine-build"
    local merged_dir="$slice_root/merged"
    local merged_lib="$merged_dir/libCTurboDL.a"
    local headers_dir="$slice_root/xcfw-headers"
    mkdir -p "$PREFIX" "$BUILD_ROOT" "$merged_dir"

    local ios_sdk ios_cc ios_cxx ios_ar ios_ranlib ios_nm ios_strip
    ios_sdk="$(xcrun --sdk "$SYSROOT_NAME" --show-sdk-path)"
    ios_cc="$(xcrun --sdk "$SYSROOT_NAME" --find clang)"
    ios_cxx="$(xcrun --sdk "$SYSROOT_NAME" --find clang++)"
    ios_ar="/usr/bin/ar"
    ios_ranlib="/usr/bin/ranlib"
    ios_nm="/usr/bin/nm"
    ios_strip="/usr/bin/strip"

    # Transport + crypto + SSH
    cmake_build libressl "$LIBRESSL_SRC" \
        -DLIBRESSL_APPS=OFF -DLIBRESSL_TESTS=OFF -DENABLE_ASM=OFF
    cmake_build nghttp2 "$NGHTTP2_SRC" \
        -DENABLE_LIB_ONLY=ON -DBUILD_STATIC_LIBS=ON
    cmake_build nghttp3 "$NGHTTP3_SRC" \
        -DENABLE_LIB_ONLY=ON -DENABLE_SHARED_LIB=OFF -DENABLE_STATIC_LIB=ON
    cmake_build ngtcp2 "$NGTCP2_SRC" \
        -DENABLE_LIB_ONLY=ON -DENABLE_SHARED_LIB=OFF -DENABLE_STATIC_LIB=ON -DENABLE_OPENSSL=ON
    cmake_build libssh2 "$LIBSSH2_SRC" \
        -DCRYPTO_BACKEND=OpenSSL -DBUILD_EXAMPLES=OFF -DBUILD_STATIC_LIBS=ON
    cmake_build curl "$CURL_SRC" \
        -DBUILD_CURL_EXE=OFF -DBUILD_STATIC_LIBS=ON -DBUILD_EXAMPLES=OFF \
        -DBUILD_LIBCURL_DOCS=OFF -DBUILD_MISC_DOCS=OFF \
        -DCURL_USE_OPENSSL=ON -DCURL_USE_LIBSSH2=ON \
        -DNGHTTP2_USE_STATIC_LIBS=ON -DNGHTTP3_USE_STATIC_LIBS=ON \
        -DNGTCP2_USE_STATIC_LIBS=ON -DLIBSSH2_USE_STATIC_LIBS=ON \
        -DCURL_USE_PKGCONFIG=OFF -DCURL_USE_CMAKECONFIG=OFF \
        -DUSE_NGHTTP2=ON -DUSE_NGTCP2=ON -DCURL_USE_LIBPSL=OFF \
        -DUSE_LIBIDN2=OFF -DCURL_ZLIB=OFF -DCURL_BROTLI=OFF -DCURL_ZSTD=OFF \
        -DCURL_DISABLE_LDAP=ON -DCURL_DISABLE_LDAPS=ON -DCURL_DISABLE_HTTPSIG=ON

    # FFmpeg (LGPL, network disabled; only the media muxers/demuxers TurboDL uses)
    local ffmpeg_build="$BUILD_ROOT/ffmpeg"
    if [[ ! -f "$PREFIX/lib/libavformat.a" ]]; then
        log "Building FFmpeg ($SLICE_NAME)"
        rm -rf "$ffmpeg_build"
        mkdir -p "$ffmpeg_build"
        local ff_config=(
            --prefix="$PREFIX"
            --host-cc="/usr/bin/clang"
            --cc="$ios_cc" --cxx="$ios_cxx" --ar="$ios_ar"
            --ranlib="$ios_ranlib" --nm="$ios_nm" --strip="$ios_strip"
            --extra-cflags="-arch $SLICE_ARCH -isysroot $ios_sdk $MIN_FLAG -O2"
            --extra-ldflags="-arch $SLICE_ARCH -isysroot $ios_sdk $MIN_FLAG"
            --enable-cross-compile --target-os=darwin --arch="$SLICE_ARCH"
            --disable-shared --enable-static --disable-everything --disable-autodetect --disable-network
            --disable-programs --disable-doc --disable-debug --disable-asm --disable-x86asm
            --disable-gpl --disable-nonfree --disable-openssl --disable-libxcb
            --disable-avdevice --disable-avfilter --disable-swresample --disable-swscale
            --enable-small
            --enable-demuxer=mov,mpegts,aac,h264,hevc
            --enable-muxer=mp4,mov,mpegts,adts
            --enable-protocol=file
            --enable-parser=aac,h264,hevc
            --enable-encoder=aac,mpeg4 --enable-decoder=aac,mpeg4
            --enable-bsf=aac_adtstoasc,extract_extradata,h264_mp4toannexb,hevc_mp4toannexb
        )
        if [[ "$SLICE_ARCH" == "arm64" ]]; then
            ff_config+=(--cpu=armv8-a)
        else
            ff_config+=(--cpu=core2)
        fi
        pushd "$ffmpeg_build" >/dev/null
        "$FFMPEG_SRC/configure" "${ff_config[@]}"
        make -j"$JOBS"
        make install
        popd >/dev/null
    fi

    local required
    for required in libavformat.a libavcodec.a libavutil.a libcurl.a libssl.a libcrypto.a \
                    libnghttp2.a libnghttp3.a libngtcp2.a libssh2.a; do
        [[ -f "$PREFIX/lib/$required" ]] || die "Missing dependency library: $PREFIX/lib/$required"
    done

    # TurboDL engine (STATIC on iOS, handled natively by CMakeLists.txt)
    log "Building TurboDL engine ($SLICE_NAME)"
    cmake -S "$ROOT_DIR" -B "$ENGINE_BUILD" -G "Unix Makefiles" \
        -DCMAKE_SYSTEM_NAME=iOS \
        -DCMAKE_OSX_ARCHITECTURES="$SLICE_ARCH" \
        -DCMAKE_OSX_SYSROOT="$SYSROOT_NAME" \
        -DCMAKE_OSX_DEPLOYMENT_TARGET="$MIN_IOS" \
        -DCMAKE_BUILD_TYPE=Release \
        -DCMAKE_PREFIX_PATH="$PREFIX" \
        -DCMAKE_FIND_ROOT_PATH="$PREFIX" \
        -DCMAKE_FIND_ROOT_PATH_MODE_PACKAGE=ONLY \
        -DTD_CURL_ROOT="$PREFIX" \
        -DTD_CRYPTO_ROOT="$PREFIX" \
        -DOPENSSL_ROOT_DIR="$PREFIX" \
        -DOPENSSL_USE_STATIC_LIBS=ON \
        -DCURL_USE_STATIC_LIBS=ON \
        -DTD_SQLITE_SOURCE="$SQLITE_SRC" \
        -DTD_PUGIXML_SOURCE="$PUGIXML_SRC" \
        -DTD_FFMPEG_ROOT="$PREFIX" \
        -DTD_ENABLE_MEDIA=ON \
        -DTD_LIBTORRENT_SOURCE="$LIBTORRENT_SRC" \
        -DTD_BOOST_ROOT="$BOOST_SRC" \
        -DTD_ENABLE_BITTORRENT=ON \
        -DTD_STATIC_BITTORRENT=ON \
        -DTD_REQUIRE_FULL_TRANSPORT=ON \
        -DTD_BUILD_CLI=OFF \
        -DTD_BUILD_JNI=OFF \
        -DBUILD_TESTING=OFF
    cmake --build "$ENGINE_BUILD" --target turbodl_engine --parallel "$JOBS"

    local engine_lib="$ENGINE_BUILD/libturbodl_engine.a"
    [[ -f "$engine_lib" ]] || die "Missing engine archive: $engine_lib"

    # Merge the engine and every static dependency into one archive.
    local -a libs=(
        "$engine_lib"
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
    local crypto
    for crypto in libngtcp2_crypto_libressl.a libngtcp2_crypto_openssl.a; do
        if [[ -f "$PREFIX/lib/$crypto" ]]; then
            libs+=("$PREFIX/lib/$crypto")
            break
        fi
    done
    local torrent_lib
    torrent_lib="$(find "$ENGINE_BUILD" -name 'libtorrent-rasterbar.a' -print -quit)"
    [[ -n "$torrent_lib" ]] || die "Missing libtorrent-rasterbar.a in $ENGINE_BUILD"
    libs+=("$torrent_lib")

    log "Merging static libraries into libCTurboDL.a ($SLICE_NAME)"
    /usr/bin/libtool -static -o "$merged_lib" "${libs[@]}"

    # Headers + Clang module map (Swift can `import CTurboDL`).
    rm -rf "$headers_dir"
    mkdir -p "$headers_dir/turbodl"
    cp "$ROOT_DIR/include/turbodl/engine.h" "$headers_dir/turbodl/engine.h"
    cat > "$headers_dir/module.modulemap" <<'EOF'
module CTurboDL {
  header "turbodl/engine.h"
  export *
}
EOF

    XCFW_ARGS+=(-library "$merged_lib" -headers "$headers_dir")
    log "Slice ready: $SLICE_NAME ($SLICE_ARCH)"
}

XCFW_ARGS=()
# shellcheck disable=SC2086
for slice in $SLICES; do
    build_slice "$slice"
done

XCFRAMEWORK="$OUT_DIR/CTurboDL.xcframework"
rm -rf "$XCFRAMEWORK"
log "Creating $XCFRAMEWORK"
xcodebuild -create-xcframework \
    ${XCFW_ARGS[@]+"${XCFW_ARGS[@]}"} \
    -output "$XCFRAMEWORK"

log "TurboDL v$version iOS framework ready: $XCFRAMEWORK"
du -sh "$XCFRAMEWORK"
