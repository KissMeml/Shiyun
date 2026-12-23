#requires -Version 5.1
<#
.SYNOPSIS
  拾云下载并发测速脚本：同一文件按 1/4/8/16/32/64 连接逐档测速，输出 CSV。

.EXAMPLE
  # 1) 查看当前 App 里已登录的账号（确认测的是非会员号）
  .\scripts\speedtest.ps1 -ListAccounts

  # 2) 测一个网盘分享链接（先关闭拾云客户端，避免状态文件同时读写）
  .\scripts\speedtest.ps1 -Link "https://pan.quark.cn/s/xxxxxxxx" -Pwd "" -Conns 1,4,8,16,32,64

  # 3) 测 curl/直链（请求头从 App 的“导出直链”拿）
  .\scripts\speedtest.ps1 -Url "https://..." -Header "Cookie: ..." -Header "User-Agent: ..."

  # 4) 使用 JSON 配置批量测多个用例
  .\scripts\speedtest.ps1 -Config .\speedtest.json -Seconds 20 -Runs 2
#>
param(
  [string]$Link = "",
  [string]$Pwd = "",
  [string]$Url = "",
  [string]$Platform = "direct",
  [string[]]$Header = @(),
  [string]$Item = "",
  [string]$AccountId = "",
  [string]$Conns = "1,4,8,16,32,64",
  [int]$Seconds = 20,
  [int]$Warmup = 5,
  [int]$Runs = 1,
  [int]$BlockMB = 16,
  [int]$HttpVersion = 1,
  [string]$Config = "",
  [string]$DataDir = "",
  [string]$Out = "",
  [string]$WorkDir = "",
  [string]$Dll = "",
  [switch]$Adaptive,
  [switch]$SlowStart,
  [switch]$DryRun,
  [switch]$ListAccounts,
  [switch]$AllowLoopback
)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
Push-Location $root
try {
  if (-not $env:TURBODL_ENGINE_DLL) {
    $candidates = @()
    if ($Dll) { $candidates += $Dll }
    if ($env:LOCALAPPDATA) {
      $candidates += (Join-Path $env:LOCALAPPDATA "Programs\Shiyun\turbodl_engine.dll")
    }
    $candidates += (Join-Path $root "turbodl_engine.dll")
    $candidates += (Join-Path $root "native\windows-x86_64\turbodl_engine.dll")
    foreach ($c in $candidates) {
      if ($c -and (Test-Path -LiteralPath $c)) {
        $env:TURBODL_ENGINE_DLL = (Resolve-Path -LiteralPath $c).Path
        break
      }
    }
  }

  $goArgs = @("run", "./cmd/speedprobe")
  if ($DataDir)     { $goArgs += @("-data-dir", $DataDir) }
  if ($Config)      { $goArgs += @("-config", $Config) }
  if ($Link)        { $goArgs += @("-link", $Link) }
  if ($Pwd)         { $goArgs += @("-pwd", $Pwd) }
  if ($Url)         { $goArgs += @("-url", $Url, "-platform", $Platform) }
  foreach ($h in $Header) { $goArgs += @("-header", $h) }
  if ($Item)        { $goArgs += @("-item", $Item) }
  if ($AccountId)   { $goArgs += @("-account-id", $AccountId) }
  if (-not $ListAccounts) {
    if ($Conns)     { $goArgs += @("-conns", $Conns) }
    $goArgs += @("-seconds", "$Seconds", "-warmup", "$Warmup", "-runs", "$Runs")
    $goArgs += @("-block-mb", "$BlockMB", "-http-version", "$HttpVersion")
  }
  if ($Out)         { $goArgs += @("-out", $Out) }
  if ($WorkDir)     { $goArgs += @("-work-dir", $WorkDir) }
  if ($Adaptive)    { $goArgs += "-adaptive" }
  if ($SlowStart)   { $goArgs += "-slow-start" }
  if ($DryRun)      { $goArgs += "-dry-run" }
  if ($ListAccounts){ $goArgs += "-list-accounts" }
  if ($AllowLoopback){ $goArgs += "-allow-loopback" }

  & go @goArgs
  if ($LASTEXITCODE -ne 0) {
    throw "speedprobe 退出码 $LASTEXITCODE"
  }
} finally {
  Pop-Location
}
