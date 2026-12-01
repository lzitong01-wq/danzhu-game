#requires -Version 5.1
<#
.SYNOPSIS
  一键构建《！？珠珠？！》的 Android APK。

.DESCRIPTION
  默认导出 release 签名版（需要 export_presets.cfg 里配好 keystore/release）。
  加 -DebugBuild 则用 debug keystore 导出调试版。

  脚本会自动推导项目根目录（本脚本所在 tools/ 的上一级），
  Godot / JDK / Android SDK 的默认路径按当前开发机填写，可用参数覆盖。

.PARAMETER GodotExe
  Godot 4.6.3 可执行文件路径。

.PARAMETER JavaHome
  JDK 17 根目录（Godot 的 Android 导出必须用 JDK 17）。

.PARAMETER AndroidSdk
  Android SDK 根目录（需含 build-tools 与 platform-tools）。

.PARAMETER DebugBuild
  导出 debug 版而不是 release 版（不能叫 Debug，会和 PowerShell 通用参数冲突）。

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File tools\build_apk.ps1

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File tools\build_apk.ps1 -DebugBuild
#>
[CmdletBinding()]
param(
    [string]$ProjectRoot = '',
    [string]$GodotExe    = 'D:\Godot_v4.6.3-stable_win64.exe\Godot_v4.6.3-stable_win64.exe',
    [string]$JavaHome    = 'C:\Users\25920\jdk-17',
    [string]$AndroidSdk  = 'C:\Users\25920\AppData\Local\Android\Sdk',
    [string]$Preset      = 'Android',
    [string]$OutApk      = 'build\zhuzhu-fate.apk',
    [switch]$DebugBuild
)

$ErrorActionPreference = 'Stop'

# $PSScriptRoot 在 param 默认值里取不到，必须在脚本体内推导
if ([string]::IsNullOrWhiteSpace($ProjectRoot)) {
    $ProjectRoot = Split-Path -Parent $PSScriptRoot
}
$ProjectRoot = (Resolve-Path -LiteralPath $ProjectRoot).Path

function Fail([string]$msg) {
    Write-Host ''
    Write-Host '========== BUILD FAILED ==========' -ForegroundColor Red
    Write-Host $msg -ForegroundColor Red
    Write-Host '===================================' -ForegroundColor Red
    exit 1
}

function Check([string]$name, [string]$path, [string]$hint) {
    if (-not (Test-Path -LiteralPath $path)) {
        Fail "$name 不存在：$path`n提示：$hint"
    }
    Write-Host "  OK  $name" -ForegroundColor DarkGray
}

# ---------- 1. 环境校验 ----------
Write-Host ''
Write-Host '[1/5] 校验环境' -ForegroundColor Cyan
Check '项目根目录'   $ProjectRoot                            '确认脚本放在 <项目>/tools/ 下'
Check 'Godot'        $GodotExe                               '改 -GodotExe 参数指向你的 Godot 4.6.3'
Check 'JDK 17'       (Join-Path $JavaHome 'bin\java.exe')    'Godot 的 Android 导出只支持 JDK 17，改 -JavaHome'
Check 'Android SDK'  $AndroidSdk                             '改 -AndroidSdk 指向 SDK 根目录'
Check '导出预设'     (Join-Path $ProjectRoot 'project.godot') '确认项目完整'

$env:JAVA_HOME = $JavaHome
$env:PATH = (Join-Path $JavaHome 'bin') + ';' + $env:PATH

# 某些终端会同时设置 HTTP_PROXY 与 http_proxy（Windows 环境变量不区分大小写），
# Start-Process 构造环境字典时会因重复键报错，这里清掉小写副本。
foreach ($name in 'http_proxy', 'https_proxy', 'all_proxy', 'no_proxy') {
    if (Test-Path -LiteralPath "Env:$name") {
        Remove-Item -LiteralPath "Env:$name" -ErrorAction SilentlyContinue
    }
}

# ---------- 2. 重新导入资源 ----------
Write-Host ''
Write-Host '[2/5] 导入资源（--headless --import）' -ForegroundColor Cyan
$importArgs = @('--headless', '--path', $ProjectRoot, '--import')
$p = Start-Process -FilePath $GodotExe -ArgumentList $importArgs -Wait -PassThru -NoNewWindow
if ($p.ExitCode -ne 0) { Fail "资源导入失败（退出码 $($p.ExitCode)）" }
Write-Host '  OK' -ForegroundColor DarkGray

# ---------- 3. 导出 APK ----------
Write-Host ''
Write-Host '[3/5] 导出 APK' -ForegroundColor Cyan
$outFull = Join-Path $ProjectRoot $OutApk
$outDir = Split-Path -Parent $outFull
if (-not (Test-Path -LiteralPath $outDir)) { New-Item -ItemType Directory -Path $outDir -Force | Out-Null }
if (Test-Path -LiteralPath $outFull) { Remove-Item -LiteralPath $outFull -Force }

$exportFlag = if ($DebugBuild) { '--export-debug' } else { '--export-release' }
$exportArgs = @('--headless', '--path', $ProjectRoot, $exportFlag, $Preset, $OutApk)
Write-Host "  命令：$exportFlag `"$Preset`" $OutApk" -ForegroundColor DarkGray

$p = Start-Process -FilePath $GodotExe -ArgumentList $exportArgs -Wait -PassThru -NoNewWindow
if ($p.ExitCode -ne 0) {
    Fail @"
导出失败（退出码 $($p.ExitCode)）

常见原因：
  - 找不到发布密钥库 → 在 export_presets.cfg 里补 keystore/release、release_user、release_password
  - 导出模板缺失 → 跑 python tools/extract_android_templates.py
  - JDK 版本不对 → 必须是 17，不能是 8 或 21
"@
}
if (-not (Test-Path -LiteralPath $outFull)) { Fail "导出命令成功但没生成文件：$outFull" }

$sizeMB = [math]::Round((Get-Item -LiteralPath $outFull).Length / 1MB, 2)
Write-Host "  OK  $OutApk ($sizeMB MB)" -ForegroundColor DarkGray

# ---------- 4. 校验包信息 ----------
Write-Host ''
Write-Host '[4/5] 校验 APK' -ForegroundColor Cyan
$buildTools = Get-ChildItem -LiteralPath (Join-Path $AndroidSdk 'build-tools') -Directory -ErrorAction SilentlyContinue |
              Sort-Object Name -Descending | Select-Object -First 1
if ($null -eq $buildTools) {
    Write-Host '  WARN 找不到 build-tools，跳过校验' -ForegroundColor Yellow
} else {
    $aapt = Join-Path $buildTools.FullName 'aapt.exe'
    $apksigner = Join-Path $buildTools.FullName 'apksigner.bat'

    # aapt 不支持非 ASCII 路径，先复制到临时 ASCII 路径
    $tmpApk = Join-Path $env:TEMP 'zhuzhu_verify.apk'
    Copy-Item -LiteralPath $outFull -Destination $tmpApk -Force

    if (Test-Path -LiteralPath $aapt) {
        # aapt（build-tools 34 自带）解析 Godot 4.6 的 manifest 可能报
        # "attribute is not an integer value"，属工具版本问题，不影响 APK 本身。
        # 这里合并 stderr 并容错，解析失败只提示、不中断。
        # 用 cmd /c 调用：aapt 会把解析告警写到 stderr，
        # 直接 & 调用会被 PowerShell 当成 ErrorRecord 中断脚本。
        $badging = cmd /c "`"$aapt`" dump badging `"$tmpApk`" 2>&1"
        $lines = $badging | Select-String -Pattern '^package:|^application-label:|^sdkVersion|^targetSdkVersion|^native-code'
        if ($lines) {
            Write-Host '  --- 包信息 ---' -ForegroundColor DarkGray
            $lines | ForEach-Object { Write-Host "  $($_.Line)" -ForegroundColor DarkGray }
        } else {
            Write-Host '  WARN aapt 无法解析该 manifest（工具版本较旧），已跳过包信息；以 apksigner 结果为准' -ForegroundColor Yellow
        }
    }

    if (Test-Path -LiteralPath $apksigner) {
        $verify = cmd /c "`"$apksigner`" verify --verbose `"$tmpApk`" 2>&1"
        if ($LASTEXITCODE -ne 0) {
            Remove-Item -LiteralPath $tmpApk -Force -ErrorAction SilentlyContinue
            Fail "签名校验失败：`n$($verify -join "`n")"
        }
        Write-Host '  OK  签名校验通过（apksigner Verifies）' -ForegroundColor DarkGray
    }
    Remove-Item -LiteralPath $tmpApk -Force -ErrorAction SilentlyContinue
}

# ---------- 5. 输出摘要 ----------
Write-Host ''
Write-Host '[5/5] 完成' -ForegroundColor Cyan
$hash = (Get-FileHash -LiteralPath $outFull -Algorithm SHA256).Hash
Write-Host ''
Write-Host '  APK     : ' -NoNewline; Write-Host $outFull -ForegroundColor Green
Write-Host '  大小    : ' -NoNewline; Write-Host "$sizeMB MB" -ForegroundColor Green
Write-Host '  SHA256  : ' -NoNewline; Write-Host $hash -ForegroundColor Green
Write-Host ''
