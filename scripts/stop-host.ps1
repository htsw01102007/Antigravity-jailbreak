# Đóng Antigravity và **chờ tiến trình thoát hẳn** (bao gồm cả cây tiến trình con)
#
# Bối cảnh lỗi cũ: trước đây chỉ dùng `Stop-Process -Force` + chờ 3 giây. Cây tiến trình con của Electron
# (language_server.exe, v.v.) thường giải phóng file handle chậm hơn tiến trình chính vài giây,
# dẫn đến tầng binary ngay sau đó bị lỗi "locked".
# Hiện tại: dùng taskkill /F /T để đóng cả cây con, sau đó lặp kiểm tra đến khi không còn trong bảng tiến trình (tối đa 25 giây).

function Stop-AntigravityAndWait {
  param(
    [int]$TimeoutSeconds = 25,
    [string[]]$Names = @('Antigravity', 'language_server')
  )
  $killed = 0
  foreach ($n in $Names) {
    $procs = @(Get-Process -Name $n -ErrorAction SilentlyContinue)
    if ($procs.Count -eq 0) { continue }
    $killed += $procs.Count
    # Khi taskkill gặp "tiến trình đã thoát theo cây cha", nó ghi ERROR vào stderr; nếu phía gọi
    # đặt $ErrorActionPreference='Stop' thì có thể dừng cả script. Tạm hạ xuống Continue và nuốt đầu ra.
    $prevEap = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    foreach ($p in $procs) {
      if (-not (Get-Process -Id $p.Id -ErrorAction SilentlyContinue)) { continue }
      # /T = kèm cây tiến trình con; /F = cưỡng bức
      & taskkill.exe /F /T /PID $p.Id 2>&1 | Out-Null
    }
    $ErrorActionPreference = $prevEap
  }
  if ($killed -eq 0) { return 0 }

  $deadline = (Get-Date).AddSeconds($TimeoutSeconds)
  while ((Get-Date) -lt $deadline) {
    $left = 0
    foreach ($n in $Names) {
      $left += @(Get-Process -Name $n -ErrorAction SilentlyContinue).Count
    }
    if ($left -eq 0) { return $killed }
    Start-Sleep -Milliseconds 400
  }
  # Hết thời gian chờ vẫn trả về để phía gọi tự xử lý (tầng binary vẫn có cơ chế xử lý locked)
  return $killed
}
