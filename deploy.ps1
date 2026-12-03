<#
  deploy.ps1 —— 一键把站点发布到 GitHub Pages（不需要买域名）

  第一次用：
    .\deploy.ps1 -User 你的GitHub用户名

  如果仓库名不是 "<用户名>.github.io"（也就是项目站点）：
    .\deploy.ps1 -User 你的GitHub用户名 -Repo gebohrt-blog

  想顺便提交并推送（需要本机已登录 GitHub / 配好凭据）：
    .\deploy.ps1 -User 你的GitHub用户名 -Push
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$User,

    [string]$Repo = "",

    [string]$Message = "更新站点",

    [switch]$Push
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $MyInvocation.MyCommand.Definition
Set-Location $root

# ---------- 1. 算出站点地址 ----------
if ([string]::IsNullOrWhiteSpace($Repo) -or $Repo -eq "$User.github.io") {
    $RepoName = "$User.github.io"
    $BaseUrl  = "https://$User.github.io/"
    $Kind     = "用户站点（地址就是 https://$User.github.io/）"
} else {
    $RepoName = $Repo
    $BaseUrl  = "https://$User.github.io/$Repo/"
    $Kind     = "项目站点（地址是 https://$User.github.io/$Repo/）"
}

Write-Host ""
Write-Host "  站点类型 : $Kind" -ForegroundColor Cyan
Write-Host "  仓库名   : $RepoName" -ForegroundColor Cyan
Write-Host "  baseURL  : $BaseUrl" -ForegroundColor Cyan
Write-Host ""

# ---------- 2. 写回 hugo.toml ----------
$tomlPath = Join-Path $root 'hugo.toml'
if (-not (Test-Path $tomlPath)) { throw "找不到 hugo.toml，请确认脚本放在站点根目录。" }

$toml = [System.IO.File]::ReadAllText($tomlPath, [System.Text.Encoding]::UTF8)
$newToml = [regex]::Replace($toml, '(?m)^baseURL\s*=\s*".*?"', 'baseURL = "' + $BaseUrl + '"')
if ($newToml -eq $toml) {
    Write-Host "  baseURL 没有变化，跳过。" -ForegroundColor DarkGray
} else {
    [System.IO.File]::WriteAllText($tomlPath, $newToml, (New-Object System.Text.UTF8Encoding($false)))
    Write-Host "  已更新 hugo.toml 的 baseURL" -ForegroundColor Green
}

# ---------- 3. 先本地构建一次，确认没问题 ----------
$hugo = (Get-Command hugo -ErrorAction SilentlyContinue)
if (-not $hugo) {
    $hugoExe = Get-ChildItem "$env:LOCALAPPDATA\Microsoft\WinGet\Packages" -Recurse -Filter hugo.exe -ErrorAction SilentlyContinue |
        Select-Object -First 1 -ExpandProperty FullName
    if (-not $hugoExe) { throw "没找到 hugo，请先安装 Hugo Extended（winget install Hugo.Hugo.Extended）。" }
} else {
    $hugoExe = $hugo.Source
}

Write-Host "  正在本地构建……" -ForegroundColor DarkGray
& $hugoExe --minify --gc --cleanDestinationDir | Out-Host
if ($LASTEXITCODE -ne 0) { throw "构建失败，先把上面的报错修掉再部署。" }
Write-Host "  构建通过，产物在 public/" -ForegroundColor Green

# ---------- 4. 提交 ----------
if ($Push) {
    $dirty = (git status --porcelain)
    if ($dirty) {
        git add -A
        git commit -q -m $Message
        Write-Host "  已提交：$Message" -ForegroundColor Green
    } else {
        Write-Host "  没有改动需要提交。" -ForegroundColor DarkGray
    }

    $remote = (git remote 2>$null)
    $url = "https://github.com/$User/$RepoName.git"
    if ($remote -contains 'origin') {
        git remote set-url origin $url
    } else {
        git remote add origin $url
    }
    Write-Host "  正在推送到 $url ……" -ForegroundColor DarkGray
    git push -u origin main
    if ($LASTEXITCODE -ne 0) { throw "推送失败：请先在 GitHub 上建好仓库 $RepoName，并确认本机已登录。" }
    Write-Host "  推送完成。" -ForegroundColor Green
}

# ---------- 5. 告诉用户下一步 ----------
Write-Host ""
Write-Host "接下来（只在第一次需要，全是网页上点几下）：" -ForegroundColor Yellow
Write-Host "  1. 打开 https://github.com/new"
Write-Host "     仓库名填：$RepoName"
Write-Host "     不要勾选 README / .gitignore / License（保持空仓库）"
Write-Host "  2. 回到仓库页面 → Settings → Pages"
Write-Host "     Source 选 GitHub Actions（不要选 Deploy from a branch）"
Write-Host "  3. 如果还没推送过，运行："
Write-Host "     git remote add origin https://github.com/$User/$RepoName.git"
Write-Host "     git push -u origin main"
Write-Host "     （或者加上 -Push 参数让本脚本代劳）"
Write-Host "  4. 等 Actions 里的 Deploy Hugo site to GitHub Pages 任务变成绿勾"
Write-Host "     然后访问：$BaseUrl"
Write-Host ""