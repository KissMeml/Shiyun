@echo off
chcp 65001 >nul
setlocal
set "HDC=D:\Huawei\ohos-emulator\sdk\default\openharmony\toolchains\hdc.exe"
if not exist "%HDC%" set "HDC=hdc"
cd /d "%~dp0"
set "HAP="
for /f "delims=" %%i in ('dir /b /o-d "Shiyun-*-signed.hap" 2^>nul') do if not defined HAP set "HAP=%%i"
if not defined HAP (
  echo 没找到签名 HAP，请确认本脚本放在 harmony\dist 目录里。
  pause
  exit /b 1
)
"%HDC%" list targets 2>nul | findstr /i "127.0.0.1:5555" >nul
if errorlevel 1 (
  echo 没检测到模拟器（127.0.0.1:5555），尝试使用当前唯一连接的设备...
) else (
  set "HDCFULL=%HDC% -t 127.0.0.1:5555"
)
if not defined HDCFULL set "HDCFULL=%HDC%"
echo 正在安装 %HAP% ...
%HDCFULL% install -r "%HAP%"
if errorlevel 1 (
  echo 覆盖安装失败（通常是签名不一致），改为卸载后重装，会清空应用数据...
  %HDCFULL% uninstall com.kissmeml.shiyun >nul 2>nul
  %HDCFULL% install "%HAP%"
  if errorlevel 1 (
    echo 安装失败。
    pause
    exit /b 1
  )
)
%HDCFULL% shell aa start -a EntryAbility -b com.kissmeml.shiyun >nul
echo.
echo 安装完成并已启动拾云。
pause
