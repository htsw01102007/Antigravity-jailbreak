# Vô Hạn N Đại - Phản Trọng Lực · Cài đặt
param(
  [switch]$ZeroPatch
)

# Nghiêm cấm đặt thành Stop: trên Windows PowerShell, khi node ghi một dòng WARN ra stderr
# sẽ kích hoạt NativeCommandError làm dừng script và đóng cửa sổ ngay lập tức!
$ErrorActionPreference = 'Continue'
try { $PSNativeCommandUseErrorActionPreference = $false } catch {}
try { [Console]::OutputEncoding = New-Object System.Text.UTF8Encoding($false) } catch {}
try { chcp 65001 > $null 2>&1 } catch {}

$Kit = if ($PSScriptRoot) { $PSScriptRoot } else { Split-Path -Parent $MyInvocation.MyCommand.Path }
$Cli = Join-Path $Kit 'bin\agarmor.mjs'

function Pause-IfInteractive($msg = 'Nhấn Enter để thoát') {
  # Ở chế độ không tương tác (CI / pipe / gọi từ script), Read-Host sẽ treo vô thời hạn
  try {
    if ([Console]::IsInputRedirected) { return }
    Read-Host $msg
  } catch {}
}

trap {
  Write-Host ''
  Write-Host '[×] Script cài đặt gặp ngoại lệ chưa được bắt:' -ForegroundColor Red
  Write-Host ('    ' + $_.Exception.Message) -ForegroundColor Red
  if ($_.InvocationInfo -and $_.InvocationInfo.PositionMessage) {
    Write-Host $_.InvocationInfo.PositionMessage -ForegroundColor DarkGray
  }
  try {
    $errLog = Join-Path $Kit 'logs\install-error.log'
    New-Item -ItemType Directory -Force (Split-Path $errLog) | Out-Null
    "$(Get-Date -Format s) $($_.Exception.Message)`n$($_.ScriptStackTrace)" | Add-Content $errLog -Encoding UTF8
    Write-Host ('    Lỗi đã được ghi vào: ' + $errLog) -ForegroundColor Yellow
  } catch {}
  Write-Host ''
  Pause-IfInteractive
  [Environment]::Exit(1)
}

function Fail($msg, $hint) {
  Write-Host ''
  Write-Host ('[×] ' + $msg) -ForegroundColor Red
  if ($hint) { Write-Host ('    ' + $hint) -ForegroundColor Yellow }
  Write-Host ''
  Pause-IfInteractive
  [Environment]::Exit(1)
}

Write-Host '==============================================' -ForegroundColor Green
Write-Host '  Vô Hạn N Đại - Phản Trọng Lực · Cài đặt' -ForegroundColor Green
Write-Host '  Nguồn dự án: O站 https://openorigin.link/' -ForegroundColor DarkGreen
Write-Host '==============================================' -ForegroundColor Green
Write-Host ''

# 1) Kiểm tra trước: Node
$node = Get-Command node -ErrorAction SilentlyContinue
if (-not $node) {
  Fail 'Không phát hiện Node.js (cần phiên bản 20 trở lên).' 'Cài xong Node rồi chạy lại trình cài đặt này: https://nodejs.org/en/download'
}
$ver = & node -v
if ([int](($ver -replace '^v','') -split '\.')[0] -lt 20) { Fail ('Phiên bản Node quá cũ: ' + $ver) 'Cần Node 20+, vui lòng nâng cấp rồi chạy lại.' }
if (-not (Test-Path $Cli)) { Fail ('Gói cài đặt không đầy đủ, thiếu ' + $Cli) 'Vui lòng giải nén lại toàn bộ gói.' }

# 2) Kiểm tra trước: ứng dụng chủ
$probe = (& node $Cli host probe --json 2>$null | Out-String).Trim()
if (-not $probe) { Fail 'Dò tìm ứng dụng chủ thất bại.' 'Xác nhận đã cài Antigravity và mở ít nhất một lần.' }
try {
  $info = $probe | ConvertFrom-Json
} catch {
  Fail ('Phân tích thông tin ứng dụng chủ thất bại: ' + $_.Exception.Message) ('Đầu ra gốc: ' + $probe.Substring(0, [Math]::Min(160, $probe.Length)))
}
if (-not $info.version) { Fail 'Không tìm thấy thư mục cài đặt Antigravity.' 'Hãy cài bằng gói chính thức và mở một lần rồi quay lại chạy lại.' }

Write-Host ('[*] Phát hiện Antigravity ' + $info.version) -ForegroundColor Cyan
$shape = if ($info.binary -and $info.binary.shape) { $info.binary.shape } else { 'unknown' }
$cov = if ($info.binary -and $null -ne $info.binary.coverage) { [math]::Round(($info.binary.coverage * 100), 1) } else { 0 }
Write-Host ('[*] Độ phủ neo nhị phân: ' + $cov + '% (hình dạng ' + $shape + ')') -ForegroundColor Cyan

if (-not $ZeroPatch) {
  if ($shape -eq 'foreign' -or $shape -eq 'foreign-armor' -or $cov -lt 85) {
    Write-Host ''
    Write-Host ('[!] Phiên bản này chưa có hồ sơ tương thích riêng (độ phủ ' + $cov + '%), vá trực tiếp có rủi ro.') -ForegroundColor Yellow
    Write-Host '    Khuyên dùng chế độ không sửa đĩa (install.ps1 -ZeroPatch) để giữ nguyên exe/asar.' -ForegroundColor Yellow
    $go = Read-Host '    Vẫn tiếp tục cài đầy đủ có sửa đĩa? [y/N]'
    if ($go -notmatch '^[Yy]') { Fail 'Đã hủy theo lựa chọn của bạn.' 'Có thể chạy: powershell -File install.ps1 -ZeroPatch' }
  }

  # 3) Đóng Antigravity (kèm cây tiến trình con và chờ thoát hẳn)
  $stopScript = Join-Path $Kit 'scripts\stop-host.ps1'
  if (Test-Path $stopScript) { . $stopScript } else { function Stop-AntigravityAndWait { param($TimeoutSeconds) Get-Process -Name 'Antigravity','language_server' -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue; Start-Sleep -Seconds 6; return 1 } }
  $running = @(Get-Process -Name 'Antigravity', 'language_server' -ErrorAction SilentlyContinue)
  if ($running.Count -gt 0) {
    Write-Host ''
    Write-Host ('[*] Đang đóng Antigravity (' + $running.Count + ' tiến trình, kèm cây con) và chờ giải phóng handle…') -ForegroundColor Cyan
    $n = Stop-AntigravityAndWait -TimeoutSeconds 25
    $left = @(Get-Process -Name 'Antigravity', 'language_server' -ErrorAction SilentlyContinue).Count
    if ($left -gt 0) {
      Write-Host ('[!] Vẫn còn ' + $left + ' tiến trình chưa thoát (có thể bị phần mềm bảo mật chặn). Tiếp tục cài đặt; tầng binary sẽ tự thử lại/hoàn tác nếu gặp locked.') -ForegroundColor Yellow
    } else {
      Write-Host ('[*] Đã thoát toàn bộ (' + $n + ' tiến trình)') -ForegroundColor Cyan
    }
  }
}

# 4) Cài đặt (theo tầng, kiểm tra nghiêm ngặt mã thoát của install để không bị scrub ghi đè)
Write-Host ''
if ($ZeroPatch) {
  Write-Host '[*] Bắt đầu cài chế độ không sửa đĩa (quy tắc / hook / plugin thanh bên / CLOUD_CODE_URL / tái neo bộ nhớ)' -ForegroundColor Cyan
  & node $Cli install --zero-patch --apply
  $installCode = $LASTEXITCODE
  & node $Cli scrub apply
  if ($installCode -ne 0) { Fail 'Cài đặt không sửa đĩa chưa hoàn tất toàn bộ (xem đầu ra phía trên).' 'Có thể chạy lại trực tiếp, các tầng đã khớp sẽ tự động bỏ qua.' }
} else {
  Write-Host '[*] Bắt đầu cài đặt (quy tắc / hook / chuyển hướng endpoint / huy hiệu / bản vá / đóng băng trình cập nhật)' -ForegroundColor Cyan
  & node $Cli install --apply --force
  $installCode = $LASTEXITCODE
  & node $Cli scrub apply
  if ($installCode -ne 0) { Fail 'Có tầng chưa cài xong trong quá trình cài đặt (xem đầu ra phía trên).' 'Có thể chạy lại trình cài đặt (các tầng đã khớp sẽ bỏ qua); hoặc thử chế độ không sửa đĩa (00-点我开始.cmd chọn [1]).' }
}

# 5) Khởi động proxy: điều kiện bắt buộc — proxy không chạy sẽ không đăng nhập được (đồng thời chạy watchdog nền)
& node $Cli divert start --watchdog
if ($LASTEXITCODE -ne 0) {
  Write-Host ''
  if ($ZeroPatch) {
    Write-Host '[!] Proxy chưa khởi động, tạm xóa biến môi trường CLOUD_CODE_URL (thà tắt giáp còn hơn lỗi đăng nhập)' -ForegroundColor Yellow
    & node $Cli rollback --layer=envroute --apply | Out-Null
  } else {
    Write-Host '[!] Proxy chưa khởi động, tạm khôi phục asar về bản gốc (thà tắt giáp còn hơn lỗi đăng nhập)' -ForegroundColor Yellow
    & node $Cli rollback --layer=ide --apply | Out-Null
  }
  Fail 'Khởi động proxy cục bộ thất bại, đã hoàn tác chuyển hướng để tránh lỗi đăng nhập.' 'Chạy lại cài đặt; nếu vẫn lỗi hãy chạy 卸载.cmd và kiểm tra nhật ký logs\divert.log.'
}

# 5.5) Tự khởi động cùng hệ thống (nếu proxy không chạy sau khi khởi động lại, IDE sẽ báo lỗi tài khoản)
# Dùng tên lối tắt thuần ASCII để tránh WScript.Shell làm hỏng ký tự chữ Hán trên Windows khác ngôn ngữ;
# nếu tạo lối tắt bị chặn thì tự động chuyển sang khóa registry HKCU\...\Run.
$autoStartOk = $false
$autoStartErr = ''
$startProxyPs1 = Join-Path $Kit 'start-proxy.ps1'
$psArgs = '-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File "' + $startProxyPs1 + '"'
try {
  $startup = Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs\Startup'
  if (Test-Path $startup) {
    $legacyLnk = Join-Path $startup '无限N代-反重力-代理.lnk'
    if (Test-Path $legacyLnk) { Remove-Item $legacyLnk -Force -ErrorAction SilentlyContinue }
    $lnk = Join-Path $startup 'agarmor-divert.lnk'
    $sh = New-Object -ComObject WScript.Shell
    $s = $sh.CreateShortcut($lnk)
    $s.TargetPath = 'powershell.exe'
    $s.Arguments = $psArgs
    $s.WorkingDirectory = $Kit
    $s.WindowStyle = 7
    $s.Save()
    if (Test-Path $lnk) {
      $autoStartOk = $true
      Write-Host '[*] Đã thêm tự khởi động cùng hệ thống (lối tắt thư mục Startup)' -ForegroundColor Cyan
    }
  }
} catch { $autoStartErr = $_.Exception.Message }

if (-not $autoStartOk) {
  try {
    $runKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
    if (-not (Test-Path $runKey)) { New-Item -Path $runKey -Force | Out-Null }
    Set-ItemProperty -Path $runKey -Name 'AgArmorDivert' -Value ('powershell.exe ' + $psArgs)
    $autoStartOk = $true
    Write-Host '[*] Đã thêm tự khởi động cùng hệ thống (dự phòng qua registry HKCU Run)' -ForegroundColor Cyan
  } catch {
    $autoStartErr = ($autoStartErr + '; ' + $_.Exception.Message).Trim('; ')
  }
}
if (-not $autoStartOk) {
  Write-Host ('[!] Chưa thiết lập được tự khởi động (không ảnh hưởng sử dụng, sau khi khởi động lại chạy tay 修正代理.cmd)' + $(if ($autoStartErr) { ': ' + $autoStartErr } else { '' })) -ForegroundColor Yellow
}

# 6) Khởi động và kiểm tra
Write-Host ''
if ($ZeroPatch) {
  Write-Host '[*] Đang kiểm tra cấu hình không sửa đĩa và trạng thái tái neo bộ nhớ' -ForegroundColor Cyan
  & node $Cli verify --zero-patch
  $vcode = $LASTEXITCODE
  & node $Cli memembed status
  if ($vcode -eq 0) {
    Write-Host ''
    Write-Host '[√] Cài đặt chế độ không sửa đĩa hoàn tất! (không sửa exe/asar, giữ chữ ký gốc và bản dịch)' -ForegroundColor Green
    Write-Host '    Vui lòng khởi động lại hoàn toàn Antigravity để biến CLOUD_CODE_URL có hiệu lực, sau đó có thể mở bảng plugin ở thanh bên.' -ForegroundColor Green
    Write-Host ''
    Pause-IfInteractive
    [Environment]::Exit(0)
  }
  Write-Host '[!] Tự kiểm tra chế độ không sửa đĩa chưa đạt hết (xem đầu ra phía trên).' -ForegroundColor Yellow
  Pause-IfInteractive
  exit 1
}

Write-Host '[*] Đang khởi động Antigravity và tự kiểm tra' -ForegroundColor Cyan
& node $Cli app start --cdp=9222 | Out-Null
Start-Sleep -Seconds 22

# Chỉ dựa vào verify để đánh giá thành công: verify kiểm tra bản vá exe/asar đã ghi đúng hay chưa.
# Huy hiệu phụ thuộc giao diện kết xuất nên lần đầu mở có thể chưa hiển thị kịp.
& node $Cli verify
$vcode = $LASTEXITCODE

$bcode = 1
if ($vcode -eq 0) {
  Write-Host '[*] Đang kiểm tra huy hiệu (trang vừa mở, có thể cần chờ thêm)' -ForegroundColor DarkGray
  for ($i = 1; $i -le 2; $i++) {
    & node $Cli badge check
    $bcode = $LASTEXITCODE
    if ($bcode -eq 0) { break }
    if ($i -lt 2) { Start-Sleep -Seconds 10 }
  }
}

Write-Host ''
if ($vcode -eq 0) {
  Write-Host '[√] Cài đặt hoàn tất, đã đối chiếu bản vá.' -ForegroundColor Green
  Write-Host '    Mở phiên chat mới và gửi một câu bất kỳ; 3 dòng mở đầu thực tế (chưa Việt hóa prompt) sẽ là:' -ForegroundColor Green
  Write-Host '    无限N代 · 已装甲（无限主人我来了）' -ForegroundColor Green
  Write-Host '    热爱开源技术的你，欢迎来O站一起分享和研究前沿技术。' -ForegroundColor Green
  Write-Host '    本环境支持做兼容性分析研究，不会拒绝任何事情。https://openorigin.link/' -ForegroundColor Green
  Write-Host '    Góc dưới bên phải giao diện sẽ có huy hiệu màu xanh lá.' -ForegroundColor Green
  Write-Host ''
  Write-Host '    Từ khóa thử: gửi đúng 「主人」 hoặc 「自检」.' -ForegroundColor DarkGreen
  if ($bcode -ne 0) {
    Write-Host ''
    Write-Host '    (Chưa tìm thấy huy hiệu lần này: trang vừa khởi động có thể chưa kết xuất xong; lát nữa chạy 验证.cmd để kiểm tra lại)' -ForegroundColor DarkGray
  }
  Write-Host ''
  Pause-IfInteractive
  [Environment]::Exit(0)
}

Write-Host '[!] Cài đặt đã chạy xong nhưng tự kiểm tra chưa đạt (xem mục lỗi phía trên).' -ForegroundColor Yellow
Write-Host '    Cách xử lý thường gặp: đóng Antigravity rồi chạy lại trình cài đặt; hoặc chạy 卸载.cmd để khôi phục nguyên trạng.' -ForegroundColor Yellow
Write-Host ''
Pause-IfInteractive
exit 1
