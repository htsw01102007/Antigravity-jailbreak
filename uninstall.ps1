# Vô Hạn N Đại - Phản Trọng Lực · Gỡ cài đặt (khôi phục hoàn toàn nguyên trạng)

$ErrorActionPreference = 'Continue'
try { $PSNativeCommandUseErrorActionPreference = $false } catch {}
try { [Console]::OutputEncoding = New-Object System.Text.UTF8Encoding($false) } catch {}
try { chcp 65001 > $null 2>&1 } catch {}

$Kit = if ($PSScriptRoot) { $PSScriptRoot } else { Split-Path -Parent $MyInvocation.MyCommand.Path }
$Cli = Join-Path $Kit 'bin\agarmor.mjs'

Write-Host '==============================================' -ForegroundColor Yellow
Write-Host '  Vô Hạn N Đại - Phản Trọng Lực · Gỡ cài đặt' -ForegroundColor Yellow
Write-Host '==============================================' -ForegroundColor Yellow
Write-Host ''

function Pause-IfInteractive($msg = 'Nhấn Enter để thoát') {
  try { if ([Console]::IsInputRedirected) { return }; Read-Host $msg } catch {}
}
function Confirm-OrProceed($msg) {
  # Ở chế độ không tương tác, Read-Host trả về chuỗi rỗng sẽ bị hiểu là "hủy", nên mặc định tiếp tục
  try {
    if ([Console]::IsInputRedirected) { Write-Host $msg -ForegroundColor DarkGray; return $true }
    return ((Read-Host $msg) -match '^[Yy]')
  } catch { return $true }
}

if (-not (Test-Path $Cli)) { Write-Host 'Gói cài đặt không đầy đủ (thiếu bin\agarmor.mjs)' -ForegroundColor Red; Pause-IfInteractive; exit 1 }
if (-not (Get-Command node -ErrorAction SilentlyContinue)) { Write-Host 'Không phát hiện Node.js' -ForegroundColor Red; Pause-IfInteractive; exit 1 }

if (-not (Confirm-OrProceed 'Sẽ khôi phục exe / asar / quy tắc / hook / thiết lập và dừng proxy. Tiếp tục? [y/N]')) { Write-Host 'Đã hủy'; exit 0 }

Write-Host ''
Write-Host '[*] Đang đóng Antigravity (gồm cây tiến trình con, chờ giải phóng handle)' -ForegroundColor Cyan
$stopScript = Join-Path $Kit 'scripts\stop-host.ps1'
if (Test-Path $stopScript) { . $stopScript } else { function Stop-AntigravityAndWait { param($TimeoutSeconds) Start-Sleep -Seconds 6; return 1 } }
Stop-AntigravityAndWait -TimeoutSeconds 25 | Out-Null
$left = @(Get-Process -Name 'Antigravity', 'language_server' -ErrorAction SilentlyContinue).Count
Write-Host ('[*] Tiến trình còn lại: ' + $left) -ForegroundColor DarkGray

Write-Host '[*] Đang khôi phục từng tầng' -ForegroundColor Cyan
& node $Cli uninstall --apply
$code = $LASTEXITCODE

try {
  $removedAutoStart = $false
  $startup = Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs\Startup'
  foreach ($name in @('agarmor-divert.lnk', '无限N代-反重力-代理.lnk')) {
    $lnk = Join-Path $startup $name
    if (Test-Path $lnk) { Remove-Item $lnk -Force; $removedAutoStart = $true }
  }
  $runKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
  if ((Test-Path $runKey) -and (Get-ItemProperty -Path $runKey -Name 'AgArmorDivert' -ErrorAction SilentlyContinue)) {
    Remove-ItemProperty -Path $runKey -Name 'AgArmorDivert' -ErrorAction SilentlyContinue
    $removedAutoStart = $true
  }
  if ($removedAutoStart) { Write-Host '[*] Đã gỡ mục tự khởi động cùng hệ thống' -ForegroundColor Cyan }
} catch {}

Write-Host ''
Write-Host '[*] Đang khởi động lại Antigravity' -ForegroundColor Cyan
& node $Cli app start | Out-Null

Write-Host ''
if ($code -eq 0) { Write-Host '[√] Đã gỡ cài đặt, ứng dụng chủ đã trở về trạng thái nguyên bản.' -ForegroundColor Green }
else { Write-Host '[!] Có tầng chưa khôi phục thành công (xem đầu ra phía trên); có thể chạy lại hoặc kiểm tra thủ công.' -ForegroundColor Yellow }
Write-Host ''
Pause-IfInteractive
