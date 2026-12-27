<#
.SYNOPSIS
    Gemini 极其猫 · 银杏教室午后 动态壁纸启动脚本 (Wallpaper Engine / Lively Wallpaper)
.DESCRIPTION
    自动检测本机安装的 Wallpaper Engine 或 Lively Wallpaper，并加载本仓库的 WebGL2 实时壁纸
    或 1080p 60fps MP4 视频版壁纸。支持延迟启动（适合开机自启）与 -DryRun 无副作用自检。
.EXAMPLE
    .\scripts\start_wallpaper.ps1
    .\scripts\start_wallpaper.ps1 -Engine auto -Mode video -DelaySeconds 0
    .\scripts\start_wallpaper.ps1 -Engine lively -Mode web -DryRun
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

    [switch]$DryRun
)

$ErrorActionPreference = "Stop"

# Repo root is parent of scripts/
$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$RepoRoot  = Split-Path -Parent $ScriptDir

$WebProjectPath  = Join-Path $RepoRoot "wallpaper\project.json"
$WebIndexPath    = Join-Path $RepoRoot "wallpaper\index.html"
$Static16x9Path  = Join-Path $RepoRoot "assets\wallpaper\gemini_classroom_ginkgo_4k.png"
$Static16x10Path = Join-Path $RepoRoot "assets\wallpaper\gemini_classroom_ginkgo_16x10_2560x1600.png"
$VideoPrimary    = Join-Path $RepoRoot "assets\wallpaper\gemini_classroom_ginkgo_live_1080p_60fps.mp4"
$VideoFallback   = Join-Path $RepoRoot "动图\gemini_classroom_ginkgo_live_1080p_60fps.mp4"

function Find-WallpaperEngineExe {
    # 1. Check running process
    foreach ($procName in @("wallpaper64", "wallpaper32")) {
        $proc = Get-Process -Name $procName -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($proc -and $proc.Path -and (Test-Path -LiteralPath $proc.Path)) {
            return $proc.Path
        }
    }

    # 2. Check registry (Steam / WE)
    $regCandidates = @(
        "HKCU:\Software\WallpaperEngine",
        "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\Steam App 431960",
        "HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\Steam App 431960"
    )
    foreach ($regPath in $regCandidates) {
        if (Test-Path $regPath) {
            $item = Get-ItemProperty -Path $regPath -ErrorAction SilentlyContinue
            foreach ($prop in @("installPath", "InstallLocation")) {
                $dir = $item.$prop
                if ($dir) {
                    foreach ($exe in @("wallpaper64.exe", "wallpaper32.exe")) {
                        $candidate = Join-Path $dir $exe
                        if (Test-Path -LiteralPath $candidate) { return $candidate }
                    }
                }
            }
        }
    }

    # 3. Check common Steam library paths
    $commonDirs = @(
        "${env:ProgramFiles(x86)}\Steam\steamapps\common\wallpaper_engine",
        "${env:ProgramFiles}\Steam\steamapps\common\wallpaper_engine",
        "D:\Steam\steamapps\common\wallpaper_engine",
        "D:\SteamLibrary\steamapps\common\wallpaper_engine",
        "E:\SteamLibrary\steamapps\common\wallpaper_engine"
    )
    foreach ($dir in $commonDirs) {
        foreach ($exe in @("wallpaper64.exe", "wallpaper32.exe")) {
            $candidate = Join-Path $dir $exe
            if (Test-Path -LiteralPath $candidate) { return $candidate }
        }
    }

    return $null
}

function Find-LivelyExe {
    $proc = Get-Process -Name "Lively" -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($proc -and $proc.Path -and (Test-Path -LiteralPath $proc.Path)) {
        return $proc.Path
    }

    $candidates = @(
        (Join-Path $env:LOCALAPPDATA "Programs\Lively Wallpaper\Lively.exe"),
        (Join-Path $env:ProgramFiles "Lively Wallpaper\Lively.exe"),
        (Join-Path ${env:ProgramFiles(x86)} "Lively Wallpaper\Lively.exe")
    )
    foreach ($c in $candidates) {
        if ($c -and (Test-Path -LiteralPath $c)) { return $c }
    }

    $cmd = Get-Command "Lively.exe" -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }

    return $null
}

function Resolve-TargetFile([string]$SelectedEngine, [string]$SelectedMode, [string]$SelectedAspect) {
    if ($SelectedMode -eq "image") {
        if ($SelectedAspect -eq "16:10") {
            if (Test-Path -LiteralPath $Static16x10Path) { return $Static16x10Path }
            throw "未找到 16:10 原生静态壁纸: $Static16x10Path"
        }
        if (Test-Path -LiteralPath $Static16x9Path) { return $Static16x9Path }
        throw "未找到 16:9 4K 静态壁纸: $Static16x9Path"
    }

    if ($SelectedMode -eq "video") {
        if (Test-Path -LiteralPath $VideoPrimary) { return $VideoPrimary }
        if (Test-Path -LiteralPath $VideoFallback) { return $VideoFallback }
        throw "未找到 MP4 视频壁纸文件: $VideoPrimary"
    }

    if ($SelectedEngine -eq "wallpaper_engine") {
        if (Test-Path -LiteralPath $WebProjectPath) { return $WebProjectPath }
        throw "未找到 Wallpaper Engine 工程文件: $WebProjectPath"
    }

    if (Test-Path -LiteralPath $WebIndexPath) { return $WebIndexPath }
    throw "未找到 WebGL2 壁纸入口文件: $WebIndexPath"
}

function Get-PrimaryScreenInfo {
    try {
        Add-Type -AssemblyName System.Windows.Forms -ErrorAction Stop
        $bounds = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
        $w = [int]$bounds.Width
        $h = [int]$bounds.Height
        if ($w -le 0 -or $h -le 0) { return $null }

        $ratio = $w / [double]$h
        $target = 16.0 / 9.0
        $diff = [math]::Abs($ratio - $target)

        $label = switch ($true) {
            ([math]::Abs($ratio - (16.0/9.0))  -lt 0.03) { "16:9"; break }
            ([math]::Abs($ratio - (16.0/10.0)) -lt 0.03) { "16:10"; break }
            ([math]::Abs($ratio - (21.0/9.0))  -lt 0.08) { "21:9"; break }
            ([math]::Abs($ratio - (32.0/9.0))  -lt 0.12) { "32:9"; break }
            ([math]::Abs($ratio - (3.0/2.0))   -lt 0.03) { "3:2"; break }
            ([math]::Abs($ratio - (4.0/3.0))   -lt 0.03) { "4:3"; break }
            default { "{0:N2}:1" -f $ratio }
        }

        $zoomPct = 0.0
        $cropAxis = "无"
        if ($diff -ge 0.02) {
            if ($ratio -lt $target) {
                $zoomPct = ($target / $ratio - 1.0) * 100.0
                $cropAxis = "左右裁切"
            } else {
                $zoomPct = ($ratio / $target - 1.0) * 100.0
                $cropAxis = "上下裁切"
            }
        }

        return [PSCustomObject]@{
            Width    = $w
            Height   = $h
            Ratio    = $ratio
            Label    = $label
            Is16x9   = ($diff -lt 0.02)
            ZoomPct  = $zoomPct
            CropAxis = $cropAxis
        }
    } catch {
        return $null
    }
}

$screenInfo = Get-PrimaryScreenInfo
$weExe      = Find-WallpaperEngineExe
$livelyExe  = Find-LivelyExe

$chosenEngine = $null
$chosenExe    = $null

switch ($Engine) {
    "wallpaper_engine" {
        if (-not $weExe) { throw "未检测到 Wallpaper Engine，请确认已安装或改用 -Engine lively。" }
        $chosenEngine = "wallpaper_engine"
        $chosenExe    = $weExe
    }
    "lively" {
        if (-not $livelyExe) { throw "未检测到 Lively Wallpaper，请确认已安装或改用 -Engine wallpaper_engine。" }
        $chosenEngine = "lively"
        $chosenExe    = $livelyExe
    }
    "auto" {
        if ($weExe) {
            $chosenEngine = "wallpaper_engine"
            $chosenExe    = $weExe
        } elseif ($livelyExe) {
            $chosenEngine = "lively"
            $chosenExe    = $livelyExe
        } else {
            throw "未检测到 Wallpaper Engine 或 Lively Wallpaper。请先安装其中之一后重试。"
        }
    }
}

$resolvedAspect = if ($Aspect -ne "auto") {
    $Aspect
} elseif ($screenInfo -and $screenInfo.Label -eq "16:10") {
    "16:10"
} else {
    "16:9"
}

$targetFile = Resolve-TargetFile -SelectedEngine $chosenEngine -SelectedMode $Mode -SelectedAspect $resolvedAspect

if ($chosenEngine -eq "wallpaper_engine") {
    $launchArgs = @("-control", "openWallpaper", "-file", $targetFile)
} else {
    $launchArgs = @("setwp", "--file", $targetFile)
}

if ($screenInfo) {
    $ratioNote = if ($Mode -eq "image") {
        if ($resolvedAspect -eq "16:10") {
            "自动选用原生 16:10 静态壁纸 (2560x1600，零模糊边/零拉伸)"
        } else {
            "自动选用原生 16:9 4K 静态壁纸 (3840x2160)"
        }
    } elseif ($resolvedAspect -eq "16:10") {
        "识别为 16:10（动态壁纸无模糊边等比 cover 适配，不拉伸）"
    } elseif ($screenInfo.Is16x9) {
        "与 16:9 原图完美匹配"
    } else {
        "已自动等比 cover 适配（不拉伸，轻微{0}）" -f $screenInfo.CropAxis
    }
    Write-Host "[Screen] $($screenInfo.Width)x$($screenInfo.Height) ($($screenInfo.Label)) -> 采用 $resolvedAspect | $ratioNote"
}

if ($DryRun) {
    Write-Host "[DryRun] Engine     : $chosenEngine"
    Write-Host "[DryRun] Executable : $chosenExe"
    Write-Host "[DryRun] Mode       : $Mode"
    Write-Host "[DryRun] Aspect     : $resolvedAspect"
    Write-Host "[DryRun] Target     : $targetFile"
    Write-Host "[DryRun] Command    : `"$chosenExe`" $($launchArgs -join ' ')"
    Write-Host "[DryRun] Delay      : ${DelaySeconds}s"
    exit 0
}

if ($DelaySeconds -gt 0) {
    Start-Sleep -Seconds $DelaySeconds
}

if ($chosenEngine -eq "lively") {
    # Ensure Lively main process is running before sending setwp IPC command
    if (-not (Get-Process -Name "Lively" -ErrorAction SilentlyContinue)) {
        Start-Process -FilePath $chosenExe | Out-Null
        Start-Sleep -Seconds 5
    }
}

Start-Process -FilePath $chosenExe -ArgumentList $launchArgs | Out-Null
Write-Host "[OK] 已通过 $chosenEngine 启动壁纸: $targetFile"
