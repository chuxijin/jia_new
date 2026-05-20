# release_android.ps1
# 构建 APK + 上传到服务器 + 更新版本信息
#
# 用法：
#   .\scripts\release_android.ps1
#
# 环境变量（首次使用前设置）：
#   $env:JIA_SERVER_URL = "https://home.yzxj.vip"

param(
    [string]$ServerUrl = $env:JIA_SERVER_URL,
    [string]$Changelog = ""
)

$ErrorActionPreference = "Stop"

# ── 配置 ──
$Username = "admin"
$Password = "123456"

# ── 检查环境变量 ──
if (-not $ServerUrl) {
    Write-Host "错误: 请设置 JIA_SERVER_URL 环境变量" -ForegroundColor Red
    Write-Host '  $env:JIA_SERVER_URL = "https://home.yzxj.vip"'
    exit 1
}

# ── 读取版本号 ──
$pubspec = Get-Content "pubspec.yaml" -Raw
if ($pubspec -match "version:\s*(\d+\.\d+\.\d+)\+(\d+)") {
    $Version = $Matches[1]
    $BuildNumber = [int]$Matches[2]
} else {
    Write-Host "错误: 无法从 pubspec.yaml 解析版本号" -ForegroundColor Red
    exit 1
}

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  Jia Android Release" -ForegroundColor Cyan
Write-Host "  Version: $Version+$BuildNumber" -ForegroundColor Cyan
Write-Host "  Server:  $ServerUrl" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# ── 输入更新日志 ──
if (-not $Changelog) {
    $Changelog = Read-Host "请输入更新日志（可留空）"
}

# ── 登录获取 Token ──
Write-Host "[1/4] 登录获取 Token..." -ForegroundColor Yellow

$loginBody = @{
    username = $Username
    password = $Password
} | ConvertTo-Json -Compress

$loginResponse = curl.exe -s `
    -X POST `
    "$ServerUrl/api/v1/auth/login" `
    -H "Content-Type: application/json" `
    -d $loginBody `
    | ConvertFrom-Json

if ($loginResponse.code -ne 200) {
    Write-Host "登录失败: $($loginResponse.msg)" -ForegroundColor Red
    exit 1
}

$Token = $loginResponse.data.access_token
Write-Host "登录成功" -ForegroundColor Green

# ── 构建 ──
Write-Host "[2/4] 构建 APK..." -ForegroundColor Yellow
shorebird release android --artifact apk --flavor production --target lib/main_production.dart
if ($LASTEXITCODE -ne 0) {
    Write-Host "构建失败" -ForegroundColor Red
    exit 1
}

$ApkPath = "build\app\outputs\flutter-apk\app-production-release.apk"
if (-not (Test-Path $ApkPath)) {
    Write-Host "错误: 找不到 APK 文件: $ApkPath" -ForegroundColor Red
    exit 1
}

Write-Host "APK 大小: $([math]::Round((Get-Item $ApkPath).Length / 1MB, 1)) MB" -ForegroundColor Green

# ── 上传 APK ──
Write-Host "[3/4] 上传 APK..." -ForegroundColor Yellow

$uploadResponse = curl.exe -s `
    -X POST `
    "$ServerUrl/api/v1/sys/files/upload?folder=jia/app" `
    -H "Authorization: Bearer $Token" `
    -F "file=@$ApkPath" `
    | ConvertFrom-Json

if ($uploadResponse.code -ne 200) {
    Write-Host "上传失败: $($uploadResponse.msg)" -ForegroundColor Red
    exit 1
}

$DownloadUrl = $uploadResponse.data.url
Write-Host "上传成功: $DownloadUrl" -ForegroundColor Green

# ── 更新版本信息 ──
Write-Host "[4/4] 更新版本信息..." -ForegroundColor Yellow

$body = @{
    version       = $Version
    build_number  = $BuildNumber
    download_url  = $DownloadUrl
    changelog     = $Changelog
    force_update  = $false
} | ConvertTo-Json -Compress

$versionResponse = curl.exe -s `
    -X POST `
    "$ServerUrl/api/v1/jia/app?platform=android" `
    -H "Content-Type: application/json" `
    -H "Authorization: Bearer $Token" `
    -d $body `
    | ConvertFrom-Json

if ($versionResponse.code -ne 200) {
    Write-Host "更新版本信息失败: $($versionResponse.msg)" -ForegroundColor Red
    exit 1
}

Write-Host ""
Write-Host "========================================" -ForegroundColor Green
Write-Host "  发布成功!" -ForegroundColor Green
Write-Host "  Version: $Version+$BuildNumber" -ForegroundColor Green
Write-Host "  APK URL: $DownloadUrl" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green
