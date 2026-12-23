param(
    [switch]$SkipWindows,
    [switch]$IncludeFrontend,
    [switch]$IncludeMyGoAndroid,
    [string]$Version = "2.8.1",
    [string[]]$AndroidAbis = @("arm64-v8a", "armeabi-v7a", "x86_64"),
    [string]$GoExe = "D:\env\go1.27.4\bin\go.exe",
    [string]$NdkBinDir = "D:\Android\sdk\ndk\28.2.13676358\toolchains\llvm\prebuilt\windows-x86_64\bin",
    [string]$JavaHome = "D:\env\jdk-21.0.12+8",
    [string]$WinNativeDir = "D:\CodexResearch\turbodl-rebuild-20261116\05011-release-inputs\shared\windows-x86_64",
    [string]$AndroidNativeRoot = "D:\CodexResearch\turbodl-rebuild-20261116\05011-android-jniLibs",
    [string]$WindowsOutputRoot
)

$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $PSScriptRoot
Set-Location $Root

if ($IncludeFrontend) {
    Write-Host "==> [0/5] Building optional Astryx React frontend (frontend/dist)..."
    $feDir = Join-Path $Root "frontend"
    if (-not (Test-Path (Join-Path $feDir "node_modules"))) {
        throw "Missing frontend/node_modules. Run npm install in frontend/ first."
    }
    Push-Location $feDir
    try {
        & npm.cmd run build
        if ($LASTEXITCODE -ne 0) { throw "frontend npm run build failed" }
    } finally {
        Pop-Location
    }
}

Write-Host "==> [1/5] Running Go unit tests..."
$env:CGO_ENABLED = "0"
& $GoExe test -count=1 ./...
if ($LASTEXITCODE -ne 0) { throw "go test failed" }

if (-not $SkipWindows) {
    Write-Host "==> [2/5] Building Windows x64 binary (MyGo Native UI + TurboDL), portable zip & NSIS installer..."
    if (!$WindowsOutputRoot) { $WindowsOutputRoot = Join-Path $Root "build" }
    elseif (Test-Path (Join-Path $WindowsOutputRoot "windows-x64")) {
        throw "Candidate output already exists. Choose an unused WindowsOutputRoot."
    }
    $winOut = Join-Path $WindowsOutputRoot "windows-x64"
    New-Item -ItemType Directory -Force -Path $winOut | Out-Null
    Get-ChildItem -Path $winOut -Filter "*.dll" -ErrorAction SilentlyContinue | Remove-Item -Force

    # 编译 Windows PE 图标、DPI 清单与动态同步版本号到 .syso（自动嵌入 Shiyun.exe）
    $verParts = ($Version -replace '[^0-9.]', '').Split('.')
    $vMajor = if ($verParts.Length -ge 1 -and $verParts[0]) { $verParts[0] } else { "2" }
    $vMinor = if ($verParts.Length -ge 2 -and $verParts[1]) { $verParts[1] } else { "7" }
    $vPatch = if ($verParts.Length -ge 3 -and $verParts[2]) { $verParts[2] } else { "0" }
    $vBuild = if ($verParts.Length -ge 4 -and $verParts[3]) { $verParts[3] } else { "0" }
    $verComma = "$vMajor,$vMinor,$vPatch,$vBuild"
    $sysoPath = Join-Path $Root "yunget_windows_amd64.syso"
    $windres = Join-Path $NdkBinDir "llvm-windres.exe"
    if (Test-Path $windres) {
        $rcSrc = Join-Path $Root "resources\shiyun.rc"
        $rcTmp = Join-Path $Root "resources\shiyun.build.rc"
        $rcText = [System.IO.File]::ReadAllText($rcSrc, [System.Text.UTF8Encoding]::new($false))
        $rcText = $rcText -replace 'FILEVERSION\s+\d+,\d+,\d+,\d+', "FILEVERSION $verComma"
        $rcText = $rcText -replace 'PRODUCTVERSION\s+\d+,\d+,\d+,\d+', "PRODUCTVERSION $verComma"
        $rcText = $rcText -replace 'VALUE "FileVersion",\s*"[^"]+"', "VALUE `"FileVersion`", `"$Version`""
        $rcText = $rcText -replace 'VALUE "ProductVersion",\s*"[^"]+"', "VALUE `"ProductVersion`", `"$Version`""
        [System.IO.File]::WriteAllText($rcTmp, $rcText, [System.Text.UTF8Encoding]::new($false))
        Push-Location (Join-Path $Root "resources")
        try {
            & $windres --target=pe-x86-64 -i shiyun.build.rc -o $sysoPath
            if ($LASTEXITCODE -ne 0) { throw "llvm-windres failed" }
        } finally {
            Pop-Location
            Remove-Item -Force -ErrorAction SilentlyContinue $rcTmp
        }
    }

    $env:GOOS = "windows"
    $env:GOARCH = "amd64"
    $env:CGO_ENABLED = "0"
    $ldFlags = "-s -w -H=windowsgui -X github.com/KissMeml/Shiyun/shiyun-mygo/internal/version.Current=$Version"
    try {
        & $GoExe build -trimpath -ldflags $ldFlags -o (Join-Path $winOut "Shiyun.exe") .
        if ($LASTEXITCODE -ne 0) { throw "windows go build failed" }
    } finally {
        Remove-Item -Force -ErrorAction SilentlyContinue $sysoPath
    }

    # 防版本号漂移校验：核对 Shiyun.exe 内嵌 PE FileVersion 与目标版本完全一致
    $builtVer = (Get-Item (Join-Path $winOut "Shiyun.exe")).VersionInfo.FileVersion
    if ($builtVer -ne $Version) {
        throw "Windows binary FileVersion mismatch: got '$builtVer', expected '$Version'"
    }
    Write-Host "    Verified Shiyun.exe FileVersion=$builtVer"

    $resDst = Join-Path $winOut "resources"
    New-Item -ItemType Directory -Force -Path $resDst | Out-Null
    Copy-Item -Force (Join-Path $Root "resources\icon.png") (Join-Path $resDst "icon.png")
    if (Test-Path (Join-Path $Root "resources\installer-banner.bmp")) {
        Copy-Item -Force (Join-Path $Root "resources\installer-banner.bmp") (Join-Path $resDst "installer-banner.bmp")
    }
    if (Test-Path (Join-Path $Root "resources\icon.ico")) {
        Copy-Item -Force (Join-Path $Root "resources\icon.ico") (Join-Path $resDst "icon.ico")
    }

    if (Test-Path $WinNativeDir) {
        Get-ChildItem -Path $WinNativeDir -Filter "*.dll" | ForEach-Object {
            $dstDll = Join-Path $winOut $_.Name
            if (-not (Test-Path $dstDll) -or (Get-Item $dstDll).Length -ne $_.Length) {
                Copy-Item -Force $_.FullName $dstDll
            }
        }
    }

    # 校验核心原生 DLL 已随包复制
    $coreDll = Join-Path $winOut "turbodl_engine.dll"
    if (-not (Test-Path $coreDll)) {
        throw "Missing core native DLL in ${winOut}: turbodl_engine.dll (check WinNativeDir: $WinNativeDir)"
    }

    # Portable ZIP
    $portableZip = Join-Path $WindowsOutputRoot "Shiyun-$Version-windows-x64-portable.zip"
    if (Test-Path $portableZip) { Remove-Item -Force $portableZip }
    Compress-Archive -Path (Join-Path $winOut "Shiyun.exe"), (Join-Path $winOut "*.dll"), $resDst -DestinationPath $portableZip -Force
    Write-Host "    Windows portable zip: $portableZip"

    # Locate makensis
    $makensisExe = $null
    $cmd = Get-Command makensis -ErrorAction SilentlyContinue
    if ($cmd) {
        $makensisExe = $cmd.Source
    } else {
        foreach ($cand in @(
            (Join-Path $env:LOCALAPPDATA "mygo\nsis-3.13\makensis.exe"),
            "D:\env\nsis-3.11\makensis.exe",
            "C:\Program Files (x86)\NSIS\makensis.exe",
            "C:\Program Files\NSIS\makensis.exe"
        )) {
            if (Test-Path $cand) {
                $makensisExe = $cand
                break
            }
        }
    }

    if ($makensisExe) {
        $nsiSource = Join-Path $Root "resources\shiyun-installer.nsi"
        if (-not (Test-Path $nsiSource)) { throw "Missing installer script: $nsiSource" }
        $installerOut = Join-Path $WindowsOutputRoot "Shiyun-$Version-x64-Setup.exe"
        if (Test-Path $installerOut) { Remove-Item -Force $installerOut }
        Push-Location $winOut
        try {
            & $makensisExe "/DVERSION=$Version" "/DDIST_DIR=$winOut" "/DOUT_FILE=$installerOut" $nsiSource
            if ($LASTEXITCODE -ne 0 -or -not (Test-Path $installerOut)) { throw "makensis failed" }
        } finally {
            Pop-Location
        }
        Write-Host "    Windows NSIS installer: $installerOut (via $makensisExe)"
    } else {
        Write-Warning "makensis.exe not found; skipped NSIS installer."
    }
    Write-Host "    Windows binary: $(Join-Path $winOut 'Shiyun.exe')"
}

if ($IncludeMyGoAndroid) {
    Write-Host "==> [3/5] Building signed Release Android APKs (split ABIs + universal): $($AndroidAbis -join ', ')..."
    $androidProj = Join-Path $Root ".mygo\android"
    if (-not (Test-Path $androidProj)) {
        throw "Missing .mygo/android scaffold."
    }

    # 保留 .mygo/android/app/src/main/res/ 下已迁入的原版 2.7.48 自适应图标（mipmap-* / drawable-v24 / icon2），不再用单张 PNG 覆盖。

    $jniRoot = Join-Path $androidProj "app\src\main\jniLibs"
    if (Test-Path $jniRoot) {
        Remove-Item -Recurse -Force $jniRoot
    }

    $abiMap = @{
        "arm64-v8a"   = @{ GoArch = "arm64"; Clang = "aarch64-linux-android26-clang.cmd" }
        "armeabi-v7a" = @{ GoArch = "arm";   Clang = "armv7a-linux-androideabi26-clang.cmd" }
        "x86_64"      = @{ GoArch = "amd64"; Clang = "x86_64-linux-android26-clang.cmd" }
    }

    foreach ($abi in $AndroidAbis) {
        if (-not $abiMap.ContainsKey($abi)) { throw "Unsupported ABI: $abi" }
        $spec = $abiMap[$abi]
        $jniDir = Join-Path $jniRoot $abi
        New-Item -ItemType Directory -Force -Path $jniDir | Out-Null

        $env:GOOS = "android"
        $env:GOARCH = $spec.GoArch
        if ($abi -eq "armeabi-v7a") { $env:GOARM = "7" } else { Remove-Item Env:GOARM -ErrorAction SilentlyContinue }
        $env:CGO_ENABLED = "1"
        $env:CC = Join-Path $NdkBinDir $spec.Clang

        Write-Host "    Compiling libmygoapp.so ($abi)..."
        & $GoExe build -trimpath -buildmode=c-shared -ldflags "-s -w" -o (Join-Path $jniDir "libmygoapp.so") .
        if ($LASTEXITCODE -ne 0) { throw "android libmygoapp.so build failed ($abi)" }
        Remove-Item -Force -ErrorAction SilentlyContinue (Join-Path $jniDir "libmygoapp.h")

        $cand1 = Join-Path $AndroidNativeRoot "$abi\libturbodl_engine.so"
        $cand2 = Join-Path $Root "..\app\src\main\jniLibs\$abi\libturbodl_engine.so"
        if (Test-Path $cand1) {
            Copy-Item -Force $cand1 (Join-Path $jniDir "libturbodl_engine.so")
        } elseif (Test-Path $cand2) {
            Copy-Item -Force $cand2 (Join-Path $jniDir "libturbodl_engine.so")
        } else {
            throw "Missing libturbodl_engine.so for $abi"
        }
    }

    $gradlewBat = Join-Path $androidProj "gradlew.bat"
    if (-not (Test-Path $gradlewBat)) {
        Copy-Item -Force (Join-Path $Root "..\gradlew.bat") $gradlewBat
    }

    $env:JAVA_HOME = $JavaHome
    $env:ANDROID_HOME = "D:\Android\sdk"
    $abiCsv = ($AndroidAbis -join ",")
    Push-Location $androidProj
    try {
        & .\gradlew.bat :app:assembleRelease "-PmygoVersionName=$Version" "-PmygoAbis=$abiCsv" --no-daemon
        if ($LASTEXITCODE -ne 0) { throw "gradle assembleRelease failed" }
    } finally {
        Pop-Location
    }

    $apkOutDir = Join-Path $Root "build\android"
    New-Item -ItemType Directory -Force -Path $apkOutDir | Out-Null
    Get-ChildItem -Path $apkOutDir -Filter "*.apk" -ErrorAction SilentlyContinue | Remove-Item -Force

    $relDir = Join-Path $androidProj "app\build\outputs\apk\release"
    Get-ChildItem -Path $relDir -Filter "*.apk" | ForEach-Object {
        $base = $_.Name
        $targetName = $null
        foreach ($tag in @("arm64-v8a", "armeabi-v7a", "x86_64", "universal")) {
            if ($base -match $tag) {
                $targetName = "Shiyun-$Version-$tag.apk"
                break
            }
        }
        if (-not $targetName) { $targetName = $base }
        $dst = Join-Path $apkOutDir $targetName
        Copy-Item -Force $_.FullName $dst
        Write-Host "    Android APK: $dst ($([math]::Round((Get-Item $dst).Length / 1MB, 2)) MB)"
    }
}

Write-Host "==> [4/5] Packaging Shiyun Link Helper browser extension..."
$extSrc = Join-Path $Root "..\website\browser-extension"
if ((Test-Path $extSrc) -and (!$WindowsOutputRoot -or $WindowsOutputRoot -eq (Join-Path $Root "build"))) {
    $extZip = Join-Path $Root "build\Shiyun-Link-Helper-Extension.zip"
    if (Test-Path $extZip) { Remove-Item -Force $extZip }
    Compress-Archive -Path (Join-Path $extSrc "*") -DestinationPath $extZip -Force
    Write-Host "    Browser extension zip: $extZip"
}

Write-Host "==> [5/5] Generating SHA256SUMS.txt..."
$buildDir = if ($WindowsOutputRoot) { $WindowsOutputRoot } else { Join-Path $Root "build" }
$sumTargets = @()
if (Test-Path (Join-Path $buildDir "windows-x64\Shiyun.exe")) {
    $sumTargets += Join-Path $buildDir "windows-x64\Shiyun.exe"
}
Get-ChildItem -Path $buildDir -Filter "Shiyun-$Version-*.exe" -ErrorAction SilentlyContinue | ForEach-Object { $sumTargets += $_.FullName }
Get-ChildItem -Path $buildDir -Filter "Shiyun-$Version-*.zip" -ErrorAction SilentlyContinue | ForEach-Object { $sumTargets += $_.FullName }
if (Test-Path (Join-Path $buildDir "Shiyun-Link-Helper-Extension.zip")) {
    $sumTargets += Join-Path $buildDir "Shiyun-Link-Helper-Extension.zip"
}
Get-ChildItem -Path (Join-Path $buildDir "android") -Filter "Shiyun-$Version-*.apk" -ErrorAction SilentlyContinue | ForEach-Object { $sumTargets += $_.FullName }

$lines = foreach ($f in $sumTargets) {
    $h = (Get-FileHash -Algorithm SHA256 -Path $f).Hash.ToLowerInvariant()
    $rel = $f.Substring($buildDir.Length).TrimStart('\').Replace('\', '/')
    "$h  $rel"
}
$sumPath = Join-Path $buildDir "SHA256SUMS.txt"
[System.IO.File]::WriteAllText($sumPath, ($lines -join "`n") + "`n", [System.Text.UTF8Encoding]::new($false))
Write-Host "    Checksums written to: $sumPath"
Write-Host "DONE."
