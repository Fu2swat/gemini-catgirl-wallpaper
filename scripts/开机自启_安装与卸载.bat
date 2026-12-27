@echo off
chcp 65001 >nul
setlocal
title Gemini 极其猫动态壁纸 - 开机自启管理

echo ========================================================
echo   Gemini 极其猫 · 银杏教室午后  开机自启管理
echo ========================================================
echo.
echo   [1] 安装开机自启（自动检测引擎，WebGL2 实时交互版，推荐）
echo   [2] 安装开机自启（自动检测引擎，1080p 60fps MP4 视频版）
echo   [3] 立即测试启动壁纸（WebGL2 实时交互版）
echo   [4] 立即测试启动壁纸（MP4 视频版）
echo   [5] 卸载开机自启
echo   [0] 退出
echo.
set /p CHOICE=请输入选项编号并回车: 

set "SCRIPT_DIR=%~dp0"

if "%CHOICE%"=="1" (
    powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT_DIR%install_startup.ps1" -Engine auto -Mode web
) else if "%CHOICE%"=="2" (
    powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT_DIR%install_startup.ps1" -Engine auto -Mode video
) else if "%CHOICE%"=="3" (
    powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT_DIR%start_wallpaper.ps1" -Engine auto -Mode web -DelaySeconds 0
) else if "%CHOICE%"=="4" (
    powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT_DIR%start_wallpaper.ps1" -Engine auto -Mode video -DelaySeconds 0
) else if "%CHOICE%"=="5" (
    powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT_DIR%install_startup.ps1" -Uninstall
) else if "%CHOICE%"=="0" (
    exit /b 0
) else (
    echo [WARN] 无效选项: %CHOICE%
)

echo.
pause
