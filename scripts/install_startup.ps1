<#
.SYNOPSIS
    安装或卸载 Gemini 极其猫动态壁纸 Windows 开机自启快捷方式（无需管理员权限）。
.EXAMPLE
    .\scripts\install_startup.ps1
    .\scripts\install_startup.ps1 -Engine lively -Mode video -DelaySeconds 10
    .\scripts\install_startup.ps1 -Uninstall
#>
[CmdletBinding()]
param(
    [ValidateSet("auto", "wallpaper_engine", "lively")]
    [string]$Engine = "auto",

    [ValidateSet("web", "video", "image")]
    [string]$Mode = "web",

    [ValidateSet("auto", "16:9", "16:10")]
    [string]$Aspect = "auto",

    [ValidateRange(0, 120)]
    [int]$DelaySeconds = 8,

    [switch]$Uninstall
)

$ErrorActionPreference = "Stop"

$ScriptDir    = Split-Path -Parent $MyInvocation.MyCommand.Path
$StartScript  = Join-Path $ScriptDir "start_wallpaper.ps1"
$StartupDir   = [Environment]::GetFolderPath("Startup")
$ShortcutPath = Join-Path $StartupDir "GeminiCatgirlWallpaper.lnk"

if ($Uninstall) {
    if (Test-Path -LiteralPath $ShortcutPath) {
        Remove-Item -LiteralPath $ShortcutPath -Force
        Write-Host "[OK] 已卸载开机自启快捷方式: $ShortcutPath"
    } else {
        Write-Host "[INFO] 未找到开机自启快捷方式，无需卸载: $ShortcutPath"
    }
    exit 0
}

if (-not (Test-Path -LiteralPath $StartScript)) {
    throw "未找到启动脚本: $StartScript"
}

$psExe = (Get-Command "powershell.exe").Source
$argsStr = "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$StartScript`" -Engine $Engine -Mode $Mode -Aspect $Aspect -DelaySeconds $DelaySeconds"

$shell = New-Object -ComObject WScript.Shell
$shortcut = $shell.CreateShortcut($ShortcutPath)
$shortcut.TargetPath = $psExe
$shortcut.Arguments = $argsStr
$shortcut.WorkingDirectory = (Split-Path -Parent $ScriptDir)
$shortcut.Description = "Gemini 极其猫 · 银杏教室午后 动态壁纸开机自启"
$shortcut.WindowStyle = 7 # Minimized (extra safety against console flash)
$shortcut.Save()

Write-Host "[OK] 已安装开机自启快捷方式:"
Write-Host "     位置: $ShortcutPath"
Write-Host "     引擎: $Engine | 模式: $Mode | 延迟: ${DelaySeconds}s"
