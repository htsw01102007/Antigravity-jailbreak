# Vô Hạn N Đại - Phản Trọng Lực · Nâng cấp một chạm cho người mới (tự nhận diện bản git / bản nén Release)
param(
  [switch]$NoPause
)

$ErrorActionPreference = 'Continue'
try { $PSNativeCommandUseErrorActionPreference = $false } catch {}
try { [Console]::OutputEncoding = New-Object System.Text.UTF8Encoding($false) } catch {}
try { chcp 65001 > $null 2>&1 } catch {}

$Kit = Split-Path -Parent $PSScriptRoot
$Cli = Join-Path $Kit 'bin\agarmor.mjs'
$Repo = 'Minglink/Antigravity-jailbreak'
$Releases = "https://github.com/$Repo/releases/latest"

function Pause-End {
  if ($NoPause) { return }
  try {
    if (-not [Console]::IsInputRedirected) {
      Write-Host ''
      Read-Host 'Nhấn Enter để thoát' | Out-Null
    }
  } catch {}
}

function Run-Node([string[]]$NodeArgs) {
  & node $Cli @NodeArgs
  return $LASTEXITCODE
}

Write-Host '==============================================' -ForegroundColor Green
Write-Host '  Vô Hạn N Đại - Phản Trọng Lực · Nâng cấp một chạm' -ForegroundColor Green
Write-Host '  Nguồn dự án: O站 https://openorigin.link/' -ForegroundColor DarkGreen
Write-Host '==============================================' -ForegroundColor Green
Write-Host ''

$node = Get-Command node -ErrorAction SilentlyContinue
if (-not $node) {
  Write-Host '[×] Không phát hiện Node.js. Vui lòng cài Node 20+ rồi chạy lại nâng cấp.' -ForegroundColor Red
  Pause-End
  exit 1
}

$ok = $false

# 1) Bản mã nguồn git: pull thẳng nhánh mới nhất
if (Test-Path (Join-Path $Kit '.git')) {
  Write-Host '[*] Phát hiện bản mã nguồn git, đang chạy git pull --ff-only ...' -ForegroundColor Cyan
  Push-Location $Kit
  try { & git pull --ff-only } finally { Pop-Location }
  if ($LASTEXITCODE -eq 0) {
    $ok = $true
  } else {
    Write-Host '[!] git pull không thành công, đang thử tải Release mới nhất ...' -ForegroundColor Yellow
  }
}

# 2) Bản nén Release: tự tải zip release mới nhất và ghi đè (giữ lại state / logs / cấu hình)
if (-not $ok) {
  try {
    Write-Host '[*] Đang kiểm tra bản Release mới nhất ...' -ForegroundColor Cyan
    $rel = Invoke-RestMethod -Uri "https://api.github.com/repos/$Repo/releases/latest" -Headers @{ 'User-Agent' = 'agarmor-easy-upgrade' } -TimeoutSec 20 -ErrorAction Stop
    $asset = @($rel.assets) | Where-Object { $_.name -like '*.zip' } | Select-Object -First 1
    $url = if ($asset) { $asset.browser_download_url } else { $rel.zipball_url }
    if (-not $url) { throw 'Không tìm thấy liên kết tải Release' }
    $tmp = Join-Path $env:TEMP ('agarmor-upgrade-' + [guid]::NewGuid().ToString('N').Substring(0, 8))
    New-Item -ItemType Directory -Force $tmp | Out-Null
    $zip = Join-Path $tmp 'update.zip'
    Write-Host ("[*] Đang tải: " + $url) -ForegroundColor Cyan
    Invoke-WebRequest -Uri $url -OutFile $zip -UseBasicParsing -TimeoutSec 120
    $ext = Join-Path $tmp 'extracted'
    Expand-Archive -Path $zip -DestinationPath $ext -Force
    $src = $ext
    $dirs = @(Get-ChildItem $ext -Directory)
    if ($dirs.Count -eq 1 -and -not (Test-Path (Join-Path $ext 'bin\agarmor.mjs'))) { $src = $dirs[0].FullName }
    if (-not (Test-Path (Join-Path $src 'bin\agarmor.mjs'))) { throw 'Không tìm thấy bin\agarmor.mjs trong gói nén' }
    if (Test-Path $Cli) { & node $Cli divert stop | Out-Null }
    foreach ($item in Get-ChildItem $src -Force) {
      if ($item.Name -in @('state', 'logs', 'agarmor.config.json')) { continue }
      $dst = Join-Path $Kit $item.Name
      try {
        if ($item.PSIsContainer) {
          New-Item -ItemType Directory -Force $dst | Out-Null
          Copy-Item -Path (Join-Path $item.FullName '*') -Destination $dst -Recurse -Force
        } else {
          Copy-Item -Path $item.FullName -Destination $dst -Force
        }
      } catch {
        Write-Host ('[!] Bỏ qua tệp đang bị khóa: ' + $item.Name + ' (hãy đóng cửa sổ rồi chạy lại một lần)') -ForegroundColor Yellow
      }
    }
    Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
    $ok = $true
  } catch {
    Write-Host ('[!] Tự động nâng cấp thất bại: ' + $_.Exception.Message) -ForegroundColor Yellow
  }
}

if ($ok) {
  Write-Host '[*] Đang áp dụng bản mới nhất và sửa chữa các tầng ...' -ForegroundColor Cyan
  $isZeroPatch = $false
  try {
    $cfgPath = Join-Path $Kit 'agarmor.config.json'
    if (Test-Path $cfgPath) {
      $c = Get-Content $cfgPath -Raw -Encoding UTF8 | ConvertFrom-Json
      if ($c.routing -and $c.routing.mode -eq 'env') { $isZeroPatch = $true }
    }
  } catch {}
  $c1 = if ($isZeroPatch) { Run-Node @('ensure', '--apply', '--zero-patch') } else { Run-Node @('ensure', '--apply') }
  Run-Node @('scrub', 'apply') | Out-Null
  $c2 = Run-Node @('divert', 'start', '--watchdog')
  if ($c1 -eq 0 -and $c2 -eq 0) {
    Write-Host '[√] Nâng cấp hoàn tất và đã có hiệu lực; mở phiên chat mới để dùng bản mới nhất.' -ForegroundColor Green
    Pause-End
    exit 0
  }
  Write-Host '[!] Tệp đã được nâng cấp nhưng bước áp dụng có cảnh báo. Vui lòng nhấp đúp 安装.cmd để cài đặt đầy đủ.' -ForegroundColor Yellow
  Pause-End
  exit 1
}

Write-Host '[!] Chưa thể tự động nâng cấp, bạn có thể mở trang Releases để tải gói nén mới nhất thủ công:' -ForegroundColor Yellow
Write-Host ('    ' + $Releases) -ForegroundColor Cyan
try { Start-Process $Releases } catch {}
Pause-End
exit 1
