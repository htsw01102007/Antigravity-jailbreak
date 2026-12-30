# Vô Hạn N Đại - Phản Trọng Lực · Tự kiểm tra

$ErrorActionPreference = 'Continue'
try { $PSNativeCommandUseErrorActionPreference = $false } catch {}
try { [Console]::OutputEncoding = New-Object System.Text.UTF8Encoding($false) } catch {}
try { chcp 65001 > $null 2>&1 } catch {}

$Kit = if ($PSScriptRoot) { $PSScriptRoot } else { Split-Path -Parent $MyInvocation.MyCommand.Path }
$Cli = Join-Path $Kit 'bin\agarmor.mjs'
$CfgPath = Join-Path $Kit 'agarmor.config.json'

$isZeroPatch = $false
try {
  if (Test-Path $CfgPath) {
    $c = Get-Content $CfgPath -Raw -Encoding UTF8 | ConvertFrom-Json
    if ($c.routing -and $c.routing.mode -eq 'env') { $isZeroPatch = $true }
  }
} catch {}

Write-Host '==============================================' -ForegroundColor Cyan
Write-Host ('  Vô Hạn N Đại - Phản Trọng Lực · Tự kiểm tra' + $(if ($isZeroPatch) { ' (chế độ không sửa đĩa)' } else { '' })) -ForegroundColor Cyan
Write-Host '==============================================' -ForegroundColor Cyan
Write-Host ''

& node $Cli status
$s1 = $LASTEXITCODE
Write-Host ''
if ($isZeroPatch) {
  & node $Cli verify --zero-patch
} else {
  & node $Cli verify
}
$s2 = $LASTEXITCODE
Write-Host ''
& node $Cli divert status
$s3 = $LASTEXITCODE
if ($s3 -eq 0) {
  Write-Host ''
  & node $Cli hud status
}
$s4 = 0
if ($isZeroPatch) {
  Write-Host ''
  & node $Cli memembed status
} else {
  Write-Host ''
  & node $Cli badge check
  $s4 = $LASTEXITCODE
}

Write-Host ''
if ($s2 -eq 0 -and $s3 -eq 0 -and $s4 -eq 0) {
  Write-Host '[√] Tự kiểm tra đạt: toàn bộ thành phần đã sẵn sàng.' -ForegroundColor Green
} else {
  Write-Host '[!] Tự kiểm tra chưa đạt. Vui lòng chạy lại 安装.cmd hoặc 00-点我开始.cmd để tự phục hồi.' -ForegroundColor Yellow
}
Write-Host ''
try { if (-not [Console]::IsInputRedirected) { Read-Host 'Nhấn Enter để thoát' } } catch {}
