# Vô Hạn N Đại - Phản Trọng Lực · Khởi chạy ngầm đảm bảo proxy và watchdog đang chạy (dùng cho tự khởi động, bất biến không trùng tiến trình)
$ErrorActionPreference = 'SilentlyContinue'
try { $PSNativeCommandUseErrorActionPreference = $false } catch {}
$Kit = if ($PSScriptRoot) { $PSScriptRoot } else { Split-Path -Parent $MyInvocation.MyCommand.Path }
$Cli = Join-Path $Kit 'bin\agarmor.mjs'

$node = Get-Command node -ErrorAction SilentlyContinue
if (-not $node -or -not (Test-Path $Cli)) { exit 0 }

$log = Join-Path $Kit 'logs\autostart.log'
New-Item -ItemType Directory -Force (Split-Path $log) | Out-Null
"$(Get-Date -Format s) Đảm bảo proxy và watchdog đang chạy" | Add-Content $log -Encoding UTF8
& node $Cli divert start --watchdog *>> $log
