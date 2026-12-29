# Apple SDK build boundary

`engine.h` is the Swift-importable C interface. The module map is used for
macOS local SDK consumers and XCFramework headers. This directory is not an
iOS runtime acceptance result.

XCFramework packaging must run on a macOS host with Xcode, and must include
an arm64 iOS device library plus arm64/x86_64 simulator slices for consumers.
Simulator builds do not replace the mandatory iOS device tests.

The shared core owns foreground tasks. The host owns URLSession background
transfers and supplies completion results only after system commit. Native
BT/ED2K tasks must checkpoint on suspension. The URLSession background host
adapter and real-device validation are not implemented by this module map.

## Building CTurboDL.xcframework

On a macOS host with Xcode command line tools, CMake >= 3.24 and `python3`:

```bash
# Default: iOS device slice (arm64) -> native/dist/ios/CTurboDL.xcframework
native/engine/build-ios.sh /path/to/out-dir

# Device + host-arch simulator slice
TD_IOS_SLICES="device simulator" native/engine/build-ios.sh

# Simulator architecture override (arm64 or x86_64)
TD_IOS_SIM_ARCH=x86_64 TD_IOS_SLICES="simulator" native/engine/build-ios.sh
```

The script reads pinned dependency URLs and SHA-256 checksums from
`dependencies.lock.json`, builds every dependency and the engine for iOS
(`CMakeLists.txt` switches `turbodl_engine` to a static library when
`CMAKE_SYSTEM_NAME` is `iOS`), merges them with `/usr/bin/libtool` into
`libCTurboDL.a`, and packages headers plus the `CTurboDL` Clang module map
through `xcodebuild -create-xcframework`. Caches live under `.cache/ios-deps`.
Building the XCFramework is not an iOS runtime acceptance result; device tests
are still required.
