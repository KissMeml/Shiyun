# 拾云 Windows 安装器冒烟测试：自定义安装目录 +「浏览...」文件夹选择器
# 用法：
#   powershell -ExecutionPolicy Bypass -File shiyun-mygo\scripts\test-installer-browse.ps1
#   powershell -ExecutionPolicy Bypass -File shiyun-mygo\scripts\test-installer-browse.ps1 -DistDir <已构建产物目录>
#
# 说明：
# - 测试会把真实的 resources\shiyun-installer.nsi 改写成沙盒副本再编译：
#   隔离卸载注册表键、快捷方式写到临时目录、不 taskkill 正在运行的拾云、不启动程序，
#   因此可以安全地在本机重复执行。
# - 会在 Downloads 下创建临时目标文件夹并走真实「浏览文件夹」对话框选中它，
#   验证编辑框回填、安装落盘、注册表 InstallLocation、完成页路径与卸载清理，结束后自动删除。

param(
  [string]$DistDir = "",
  [string]$Version = "0.0.0-test",
  [string]$TargetLeaf = "Shiyun Custom 测试",
  [string]$BrowseRoot = "",
  [switch]$KeepArtifacts
)

$ErrorActionPreference = "Stop"
$RepoRoot = Split-Path -Parent $PSScriptRoot
$NsiSource = Join-Path $RepoRoot "resources\shiyun-installer.nsi"
if (-not (Test-Path $NsiSource)) { throw "Missing installer script: $NsiSource" }

$makensis = $null
$cmd = Get-Command makensis -ErrorAction SilentlyContinue
if ($cmd) { $makensis = $cmd.Source } else {
  foreach ($cand in @(
    "C:\Program Files (x86)\NSIS\makensis.exe",
    "C:\Program Files\NSIS\makensis.exe",
    (Join-Path $env:LOCALAPPDATA "mygo\nsis-3.13\makensis.exe")
  )) {
    if (Test-Path $cand) { $makensis = $cand; break }
  }
}
if (-not $makensis) { throw "makensis.exe not found (install NSIS 3.x)" }

$work = Join-Path $env:TEMP "ShiyunInstallerTest"
if (Test-Path $work) { Remove-Item -Recurse -Force $work }
New-Item -ItemType Directory -Force -Path $work, (Join-Path $work "desk"), (Join-Path $work "menu") | Out-Null

if (-not $BrowseRoot) { $BrowseRoot = Join-Path $env:USERPROFILE "Downloads" }
$TargetDir = Join-Path $BrowseRoot $TargetLeaf
$DefaultDir = Join-Path $work "default-install"
$setupExe = Join-Path $work "Shiyun-Sandbox-Setup.exe"

# 未指定产物目录时，用占位文件构造一份最小 dist，仅验证安装器交互与落盘
$ownDist = $false
if (-not $DistDir) {
  $ownDist = $true
  $DistDir = Join-Path $work "dist"
  New-Item -ItemType Directory -Force -Path (Join-Path $DistDir "resources") | Out-Null
  Copy-Item (Join-Path $RepoRoot "resources\icon.ico") (Join-Path $DistDir "resources\icon.ico")
  Copy-Item (Join-Path $RepoRoot "resources\icon.png") (Join-Path $DistDir "resources\icon.png")
  [System.IO.File]::WriteAllText((Join-Path $DistDir "Shiyun.exe"), "placeholder")
  [System.IO.File]::WriteAllText((Join-Path $DistDir "turbodl_engine.dll"), "placeholder")
  [System.IO.File]::WriteAllText((Join-Path $DistDir "libcurl-x64.dll"), "placeholder")
}

$regPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\ShiyunInstallerTest"
$installed = $false
$proc = $null
$fail = 0

function Check([bool]$cond, [string]$msg) {
  if ($cond) { Write-Output "PASS: $msg" } else { Write-Output "FAIL: $msg"; $script:fail++ }
}

function Cleanup {
  if ($script:proc -and (Get-Process -Id $script:proc.Id -ErrorAction SilentlyContinue)) {
    Stop-Process -Id $script:proc.Id -Force -ErrorAction SilentlyContinue
  }
  Get-Process | Where-Object { $_.ProcessName -eq "Un" -and $_.MainWindowTitle -like "*Shiyun*" } | Stop-Process -Force -ErrorAction SilentlyContinue
  $un = Join-Path $script:TargetDir "uninstall.exe"
  if (Test-Path $un) {
    try { Start-Process -FilePath $un -ArgumentList "/S" -Wait } catch {}
    Start-Sleep -Milliseconds 1000
  }
  if (Test-Path $script:TargetDir) { Remove-Item -Recurse -Force $script:TargetDir -ErrorAction SilentlyContinue }
  if (Test-Path $script:DefaultDir) { Remove-Item -Recurse -Force $script:DefaultDir -ErrorAction SilentlyContinue }
  if (Test-Path $script:regPath) { Remove-Item -Path $script:regPath -Recurse -Force -ErrorAction SilentlyContinue }
  if (-not $script:KeepArtifacts -and (Test-Path $script:work)) {
    Remove-Item -Recurse -Force $script:work -ErrorAction SilentlyContinue
  }
}

try {
  # 生成沙盒版 .nsi
  $src = [System.IO.File]::ReadAllText($NsiSource, [System.Text.Encoding]::UTF8)
  $sb = $src
  $sb = $sb.Replace('!define UNINST_KEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\Shiyun"',
                    '!define UNINST_KEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\ShiyunInstallerTest"')
  $sb = $sb.Replace('$DESKTOP\', (Join-Path $work "desk") + "\")
  $sb = $sb.Replace('$SMPROGRAMS\', (Join-Path $work "menu") + "\")
  $sb = $sb.Replace("nsExec::Exec 'taskkill /IM `${APP_EXE}'", "nsExec::Exec 'cmd /c exit 0'")
  $sb = $sb.Replace("nsExec::Exec 'taskkill /F /IM `${APP_EXE} /T'", "nsExec::Exec 'cmd /c exit 0'")
  $sb = [regex]::Replace($sb, '(?m)^\s*ExecShell\s+"open".*$', '  StrCpy $$0 $$0')
  $sb = $sb.Replace('${DIST_DIR}\resources\installer-banner.bmp', (Join-Path $RepoRoot 'resources\installer-banner.bmp'))
  $sandboxNsi = Join-Path $work "sandbox.nsi"
  [System.IO.File]::WriteAllText($sandboxNsi, $sb, (New-Object System.Text.UTF8Encoding -ArgumentList $true))

  Push-Location $work
  try {
    & $makensis "/V2" "/DVERSION=$Version" "/DDIST_DIR=$DistDir" "/DOUT_FILE=$setupExe" $sandboxNsi | Out-Host
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path $setupExe)) { throw "makensis failed" }
  } finally { Pop-Location }
  Write-Output "PASS: sandbox installer built"

  if (Test-Path $TargetDir) { Remove-Item -Recurse -Force $TargetDir }
  New-Item -ItemType Directory -Force -Path $TargetDir | Out-Null

  Add-Type -AssemblyName UIAutomationClient
  Add-Type -AssemblyName UIAutomationTypes
  Add-Type @"
using System;
using System.Text;
using System.Collections.Generic;
using System.Runtime.InteropServices;
public class SIW {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L,T,R,B; }
  [DllImport("user32.dll")] public static extern bool EnumChildWindows(IntPtr h, EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern int GetWindowText(IntPtr h, StringBuilder sb, int max);
  [DllImport("user32.dll")] public static extern int GetClassName(IntPtr h, StringBuilder sb, int max);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern IntPtr SendMessage(IntPtr h, uint msg, IntPtr w, IntPtr l);
  [DllImport("user32.dll", EntryPoint="SendMessageW", CharSet=CharSet.Unicode)] public static extern IntPtr SendMessageSB(IntPtr h, uint msg, IntPtr w, StringBuilder l);
  [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint msg, IntPtr w, IntPtr l);
  [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr after, int x, int y, int cx, int cy, uint flags);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd);
  public static string Text(IntPtr h) { var sb = new StringBuilder(512); GetWindowText(h, sb, 512); return sb.ToString(); }
  public static string Cls(IntPtr h) { var sb = new StringBuilder(256); GetClassName(h, sb, 256); return sb.ToString(); }
  public static string EditText(IntPtr h) { var sb = new StringBuilder(1024); SendMessageSB(h, 0x000D, (IntPtr)1024, sb); return sb.ToString(); }
  public static List<IntPtr> Kids(IntPtr p) { var r = new List<IntPtr>(); EnumChildWindows(p, (h,l) => { r.Add(h); return true; }, IntPtr.Zero); return r; }
  public static IntPtr Tops(uint pid, string titleSub) {
    IntPtr found = IntPtr.Zero;
    EnumWindows((h,l) => { uint p; GetWindowThreadProcessId(h, out p); if (p == pid && IsWindowVisible(h)) { var t = Text(h); if (titleSub == null || t.Contains(titleSub)) { found = h; return false; } } return true; }, IntPtr.Zero);
    return found;
  }
}
"@
  # NSIS 安装器是 32 位进程：TVITEMW 需按 32 位布局跨进程写入
  Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class SITV {
  [DllImport("user32.dll")] public static extern IntPtr SendMessage(IntPtr h, uint msg, IntPtr w, IntPtr l);
  [DllImport("kernel32.dll")] public static extern IntPtr OpenProcess(uint access, bool inherit, uint pid);
  [DllImport("kernel32.dll")] public static extern IntPtr VirtualAllocEx(IntPtr hp, IntPtr addr, int size, uint type, uint prot);
  [DllImport("kernel32.dll")] public static extern bool VirtualFreeEx(IntPtr hp, IntPtr addr, int size, uint type);
  [DllImport("kernel32.dll")] public static extern bool WriteProcessMemory(IntPtr hp, IntPtr addr, byte[] buf, int size, out int written);
  [DllImport("kernel32.dll")] public static extern bool ReadProcessMemory(IntPtr hp, IntPtr addr, byte[] buf, int size, out int read);
  [DllImport("kernel32.dll")] public static extern bool CloseHandle(IntPtr h);
  const uint TVM_GETNEXTITEM = 0x110A, TVM_EXPAND = 0x1102, TVM_SELECTITEM = 0x110B, TVM_GETITEMW = 0x113E;
  const uint TVGN_ROOT = 0, TVGN_NEXT = 1, TVGN_CHILD = 4, TVGN_CARET = 9, TVE_EXPAND = 2, TVIF_TEXT = 1;
  public static IntPtr Root(IntPtr tree) { return SendMessage(tree, TVM_GETNEXTITEM, (IntPtr)TVGN_ROOT, IntPtr.Zero); }
  public static IntPtr Child(IntPtr tree, IntPtr item) { return SendMessage(tree, TVM_GETNEXTITEM, (IntPtr)TVGN_CHILD, item); }
  public static IntPtr Next(IntPtr tree, IntPtr item) { return SendMessage(tree, TVM_GETNEXTITEM, (IntPtr)TVGN_NEXT, item); }
  public static bool Expand(IntPtr tree, IntPtr item) { return SendMessage(tree, TVM_EXPAND, (IntPtr)TVE_EXPAND, item) != IntPtr.Zero; }
  public static void Select(IntPtr tree, IntPtr item) { SendMessage(tree, TVM_SELECTITEM, (IntPtr)TVGN_CARET, item); }
  public static string GetText(IntPtr tree, IntPtr item, uint pid) {
    IntPtr hp = OpenProcess(0x1F0FFF, false, pid);
    if (hp == IntPtr.Zero) return "";
    IntPtr tv = VirtualAllocEx(hp, IntPtr.Zero, 64, 0x3000, 0x04);
    IntPtr buf = VirtualAllocEx(hp, IntPtr.Zero, 1024, 0x3000, 0x04);
    try {
      byte[] itemBytes = new byte[40];
      BitConverter.GetBytes((uint)TVIF_TEXT).CopyTo(itemBytes, 0);
      BitConverter.GetBytes((int)item.ToInt32()).CopyTo(itemBytes, 4);
      BitConverter.GetBytes((int)buf.ToInt32()).CopyTo(itemBytes, 16);
      BitConverter.GetBytes(512).CopyTo(itemBytes, 20);
      int written;
      WriteProcessMemory(hp, tv, itemBytes, 40, out written);
      SendMessage(tree, TVM_GETITEMW, IntPtr.Zero, tv);
      byte[] textBytes = new byte[1024];
      int read;
      ReadProcessMemory(hp, buf, textBytes, 1024, out read);
      string s = Encoding.Unicode.GetString(textBytes);
      int z = s.IndexOf('\0');
      return z >= 0 ? s.Substring(0, z) : s;
    } finally {
      VirtualFreeEx(hp, tv, 0, 0x8000);
      VirtualFreeEx(hp, buf, 0, 0x8000);
      CloseHandle(hp);
    }
  }
}
"@

  $script:proc = Start-Process -FilePath $setupExe -ArgumentList @("/D=$DefaultDir") -PassThru
  Start-Sleep -Milliseconds 1600
  $script:proc.Refresh()
  $h = $script:proc.MainWindowHandle
  Check ($h -ne [IntPtr]::Zero) "installer window opened"
  [SIW]::ShowWindow($h, 5) | Out-Null
  [SIW]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 3) | Out-Null
  [SIW]::SetForegroundWindow($h) | Out-Null
  Start-Sleep -Milliseconds 400

  $edit = [SIW]::Kids($h) | Where-Object { [SIW]::Cls($_) -eq "Edit" } | Select-Object -First 1
  $browse = [SIW]::Kids($h) | Where-Object { [SIW]::Cls($_) -eq "Button" -and [SIW]::Text($_) -like "*(&B)*" } | Select-Object -First 1
  Check ($null -ne $edit -and $null -ne $browse) "path edit box and browse button exist"
  Check ([SIW]::EditText($edit) -eq $DefaultDir) "path edit shows initial /D directory"

  [SIW]::PostMessage($browse, 0x00F5, [IntPtr]::Zero, [IntPtr]::Zero) | Out-Null
  Start-Sleep -Milliseconds 1200
  $dlg = [SIW]::Tops([uint32]$script:proc.Id, "浏览文件夹")
  Check ($dlg -ne [IntPtr]::Zero) "folder browser dialog opened"

  if ($dlg -ne [IntPtr]::Zero) {
    $tree = [SIW]::Kids($dlg) | Where-Object { [SIW]::Cls($_) -eq "SysTreeView32" } | Select-Object -First 1
    Check ($null -ne $tree) "folder tree control present"
    if ($tree) {
      $root = [SITV]::Root($tree)
      $browseRootNode = [IntPtr]::Zero
      $item = [SITV]::Child($tree, $root); $guard = 0
      while ($item -ne [IntPtr]::Zero -and $guard -lt 100) {
        $t = [SITV]::GetText($tree, $item, [uint32]$script:proc.Id)
        if ($t -match "下载|Downloads") { $browseRootNode = $item; break }
        $item = [SITV]::Next($tree, $item); $guard++
      }
      Check ($browseRootNode -ne [IntPtr]::Zero) "found Downloads node in folder tree"
      if ($browseRootNode -ne [IntPtr]::Zero) {
        [SITV]::Expand($tree, $browseRootNode) | Out-Null
        Start-Sleep -Milliseconds 700
        $target = [IntPtr]::Zero
        $item = [SITV]::Child($tree, $browseRootNode); $guard = 0
        while ($item -ne [IntPtr]::Zero -and $guard -lt 200) {
          $t = [SITV]::GetText($tree, $item, [uint32]$script:proc.Id)
          if ($t -eq $TargetLeaf) { $target = $item; break }
          $item = [SITV]::Next($tree, $item); $guard++
        }
        Check ($target -ne [IntPtr]::Zero) "found custom target folder '$TargetLeaf' under Downloads"
        if ($target -ne [IntPtr]::Zero) {
          [SITV]::Select($tree, $target)
          Start-Sleep -Milliseconds 400
          $ok = [SIW]::Kids($dlg) | Where-Object { [SIW]::Cls($_) -eq "Button" -and [SIW]::Text($_) -eq "确定" } | Select-Object -First 1
          Check ($null -ne $ok) "dialog OK button present"
          if ($ok) {
            [SIW]::PostMessage($ok, 0x00F5, [IntPtr]::Zero, [IntPtr]::Zero) | Out-Null
            Start-Sleep -Milliseconds 500
          }
        }
      }
    }
  }

  $afterPath = ""
  for ($i = 0; $i -lt 30; $i++) {
    Start-Sleep -Milliseconds 150
    $afterPath = [SIW]::EditText($edit)
    if ($afterPath -eq $TargetDir) { break }
  }
  Check ($afterPath -eq $TargetDir) "path edit updated to selected folder"

  $next = [SIW]::Kids($h) | Where-Object { [SIW]::Cls($_) -eq "Button" -and [SIW]::IsWindowVisible($_) -and [SIW]::Text($_) -like "*安装*" } | Select-Object -First 1
  Check ($null -ne $next) "install button present"
  if ($next) { [SIW]::PostMessage($next, 0x00F5, [IntPtr]::Zero, [IntPtr]::Zero) | Out-Null }
  Start-Sleep -Milliseconds 3500

  $installed = $true
  Check (-not (Test-Path $DefaultDir)) "default /D directory was NOT used"
  Check (Test-Path (Join-Path $TargetDir "Shiyun.exe")) "Shiyun.exe installed into browsed custom folder"
  Check (Test-Path (Join-Path $TargetDir "resources\icon.ico")) "resources installed into custom folder"
  Check (Test-Path (Join-Path $TargetDir "uninstall.exe")) "uninstaller installed into custom folder"
  $regLoc = (Get-ItemProperty -Path $regPath -ErrorAction SilentlyContinue).InstallLocation
  Check ($regLoc -eq $TargetDir) "registry InstallLocation points to custom folder"
  $doneLabel = [SIW]::Kids($h) | Where-Object { [SIW]::IsWindowVisible($_) -and [SIW]::Text($_) -like "*安装位置*" } | Select-Object -First 1
  Check ($doneLabel -and ([SIW]::Text($doneLabel) -like "*$TargetDir*")) "finish page shows custom install path"

  $finish = [SIW]::Kids($h) | Where-Object { [SIW]::Cls($_) -eq "Button" -and [SIW]::IsWindowVisible($_) -and [SIW]::Text($_) -like "*完成*" } | Select-Object -First 1
  if ($finish) { [SIW]::PostMessage($finish, 0x00F5, [IntPtr]::Zero, [IntPtr]::Zero) | Out-Null }
  Start-Sleep -Milliseconds 1200
  if (Get-Process -Id $script:proc.Id -ErrorAction SilentlyContinue) { Stop-Process -Id $script:proc.Id -Force }
  $script:proc = $null

  $un = Join-Path $TargetDir "uninstall.exe"
  if (Test-Path $un) {
    Start-Process -FilePath $un -ArgumentList "/S" -Wait
    Start-Sleep -Milliseconds 1000
  }
  Check (-not (Test-Path (Join-Path $TargetDir "Shiyun.exe"))) "uninstall removed program from custom folder"
  $regAfter = Get-ItemProperty -Path $regPath -ErrorAction SilentlyContinue
  Check ($null -eq $regAfter) "uninstall removed test registry key"
} finally {
  Cleanup
}

Write-Output "RESULT: fail=$fail"
if ($fail -gt 0) { exit 1 }
