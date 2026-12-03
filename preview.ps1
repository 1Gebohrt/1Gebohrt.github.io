# =============================================================
#  本地预览 / 构建脚本
#  用法：
#    .\preview.ps1                 本地预览（自动打开浏览器）
#    .\preview.ps1 -NoBrowser      只启动服务，不打开浏览器
#    .\preview.ps1 -Port 1414      换端口
#    .\preview.ps1 -Draft          连草稿（draft: true）一起显示
#    .\preview.ps1 -Build          生成静态站点到 public/
# =============================================================
param(
    [int]$Port = 1313,
    [switch]$Draft,
    [switch]$NoBrowser,
    [switch]$Build
)

$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot

function Find-Hugo {
    $cmd = Get-Command hugo -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }

    # winget 安装后不一定在 PATH 里，这里兜底找一下
    $roots = @(
        "$env:LOCALAPPDATA\Microsoft\WinGet\Packages",
        "$env:ProgramFiles\Hugo",
        "$env:USERPROFILE\scoop\shims"
    )
    foreach ($root in $roots) {
        if (-not (Test-Path $root)) { continue }
        $hit = Get-ChildItem $root -Filter 'hugo.exe' -Recurse -ErrorAction SilentlyContinue |
            Select-Object -First 1
        if ($hit) { return $hit.FullName }
    }
    return $null
}

$hugo = Find-Hugo
if (-not $hugo) {
    Write-Host ''
    Write-Host '没有找到 hugo.exe。先装一下（需要 extended 版本）：' -ForegroundColor Yellow
    Write-Host '    winget install --id Hugo.Hugo.Extended -e' -ForegroundColor Cyan
    Write-Host '装完之后关掉并重新打开终端，再运行本脚本。' -ForegroundColor Yellow
    Write-Host ''
    exit 1
}

$version = (& $hugo version) -join ' '
Write-Host "使用 Hugo：$version" -ForegroundColor DarkGray

if ($Build) {
    Write-Host '正在生成静态站点到 public/ ...' -ForegroundColor Cyan
    & $hugo --minify --cleanDestinationDir
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    Write-Host '完成：public/ 可以直接部署到任何静态托管。' -ForegroundColor Green
    exit 0
}

$hugoArgs = @(
    'server',
    '--disableFastRender',
    "--port", "$Port",
    "--baseURL", "http://localhost:$Port/"
)
if ($Draft) { $hugoArgs += '--buildDrafts' }
if (-not $NoBrowser) {
    $url = "http://localhost:$Port/"
    Start-Job -ScriptBlock {
        param($u)
        Start-Sleep -Seconds 2
        Start-Process $u
    } -ArgumentList $url | Out-Null
    Write-Host "预览地址：$url （按 Ctrl+C 停止）" -ForegroundColor Green
}

& $hugo @hugoArgs
