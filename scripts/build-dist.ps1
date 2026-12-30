# Vô Hạn N Đại Phản Trọng Lực · Đóng gói phát hành (kèm tự kiểm tra, lỗi thì dừng)
#
# Sự cố trước đây: /XD state logs của robocopy khớp theo tên ở MỌI cấp thư mục,
# làm loại luôn thư mục mã nguồn src\state\. Do đó ở đây:
#   1) Chỉ loại thư mục runtime theo đường dẫn tuyệt đối ở cấp gốc;
#   2) Đối chiếu tệp sau khi đóng gói (số lượng dự kiến vs thực tế);
#   3) Chạy kiểm tra khói phân giải module (bin/agarmor.mjs host probe).
#
# Cách dùng: powershell -NoProfile -ExecutionPolicy Bypass -File scripts\build-dist.ps1 [-Version 3.0.0]

param(
  [string]$Version = ''
)

$ErrorActionPreference = 'Stop'
$KitRoot = Split-Path -Parent $PSScriptRoot     # 仓库根
$OutDir  = Split-Path -Parent $KitRoot          # 产物落在仓库外一层，避免被判成"仓库内文件"
if (-not $Version) {
  $pkg = Get-Content (Join-Path $KitRoot 'package.json') -Raw -Encoding UTF8 | ConvertFrom-Json
  $Version = $pkg.version
}
# GitHub 的 Release 附件名不支持中文（实测：中文名被丢弃→ default.zip），
# 所以本地包用中文名，上传到 GitHub 时统一改成 Antigravity-Armor-Break-v<版本>.zip。
$Name   = '无限N代反重力破甲'
$Stage  = Join-Path $env:TEMP ('agarmor-dist-' + [guid]::NewGuid().ToString('N').Substring(0,8))
$ZipName = "$Name-v$Version.zip"
$ZipPath = Join-Path $OutDir $ZipName

# 顶层运行时目录：只排这几个绝对路径，绝不按名字匹配（src\state 必须保留）
$ExcludeDirs = @(
  (Join-Path $KitRoot '.git'),
  (Join-Path $KitRoot 'state'),
  (Join-Path $KitRoot 'logs'),
  (Join-Path $KitRoot 'dist'),
  (Join-Path $KitRoot 'node_modules')
) | Where-Object { Test-Path $_ }

function Say($m, $c = 'Gray') { Write-Host $m -ForegroundColor $c }

Say "Đang đóng gói $Name v$Version" 'Green'
Say "Kho mã: $KitRoot"
Say "Tạm: $Stage"

# ── 1) 复制 ─────────────────────────────────────────────
New-Item -ItemType Directory -Path (Join-Path $Stage $Name) -Force | Out-Null
$robo = @($KitRoot, (Join-Path $Stage $Name), '/MIR', '/NFL', '/NDL', '/NJH', '/NJS', '/NP', '/XF', '*.log', '*.bak')
if ($ExcludeDirs.Count) { $robo += @('/XD') + $ExcludeDirs }
& robocopy @robo | Out-Null
if ($LASTEXITCODE -ge 8) { throw "robocopy thất bại (exit $LASTEXITCODE)" }
# 运行时目录占位（安装器会往里写）
New-Item -ItemType Directory -Force (Join-Path $Stage "$Name\state"), (Join-Path $Stage "$Name\logs") | Out-Null

# ── 2) 文件级对账：应当打包 vs 实际打包 ──────────────────
# 注意：$env:TEMP 可能是短名（ADMINI~1），而 Get-ChildItem 返回长路径，
# 直接 Substring 会整体错位。先把两个基准都解析成真实全路径。
$KitFull = (Get-Item $KitRoot).FullName
$PkgFull = (Get-Item (Join-Path $Stage $Name)).FullName
$relList = Get-ChildItem $KitFull -Recurse -File -Force |
  ForEach-Object { $_.FullName.Substring($KitFull.Length).TrimStart('\') } |
  Where-Object { $_ -notmatch '^(state|logs|dist|node_modules|\.git)\\' -and $_ -notmatch '\.(log|bak)$' }
$pkgList = Get-ChildItem $PkgFull -Recurse -File -Force |
  ForEach-Object { $_.FullName.Substring($PkgFull.Length).TrimStart('\') }
$missing = @($relList | Where-Object { $pkgList -notcontains $_ })

Say ("Đối chiếu: dự kiến {0} / thực tế {1}" -f $relList.Count, $pkgList.Count)
if ($missing.Count -gt 0) {
  Say ("[×] Thiếu {0} tệp khi đóng gói, nguyên nhân thường do /XD loại nhầm theo tên:" -f $missing.Count) 'Red'
  $missing | Select-Object -First 15 | ForEach-Object { Say ("    " + $_) 'Red' }
  throw 'Đóng gói không đầy đủ, hủy xuất gói'
}

# 源码目录必须在（这是本次事故的直接检点）
$mustHave = @('src\state', 'src\cli', 'src\layers', 'src\host', 'src\probe', 'src\util', 'src\hud', 'src\report', 'src\score',
              'assets\hooks', 'assets\frames', 'assets\plugin', 'assets\bank', 'assets\armor.md',
              'assets\frames\eng.txt', 'assets\frames\fiction.txt', 'assets\frames\neutral.txt', 'assets\frames\home.txt',
              'profiles\hosts', 'bin', 'tests',
              'install.ps1', 'uninstall.ps1', 'verify.ps1', 'start-proxy.ps1', 'scripts\menu.ps1',
              'install.sh', 'uninstall.sh', 'start-proxy.sh', 'start.sh', 'MACOS.md',
              'install-linux.sh', 'uninstall-linux.sh', 'LINUX.md',
              '00-点我开始.cmd', '安装.cmd', '卸载.cmd', '验证.cmd', '修正代理.cmd', 'agarmor.config.json')
foreach ($p in $mustHave) {
  if (-not (Test-Path (Join-Path $Stage "$Name\$p"))) { throw "Thiếu đường dẫn quan trọng: $p" }
}
Say 'Đường dẫn quan trọng: đầy đủ' 'Green'

# ── 2.5) .ps1 必须带 UTF-8 BOM ───────────────────────────
# Windows PowerShell 5.1 读无 BOM 的 UTF-8 会按 ANSI/GBK 解，中文变乱码并直接语法报错。
# 安装入口是 安装.cmd → powershell -File install.ps1，所以 install.ps1 一旦丢 BOM，
# 用户双击就是一片 ParserError（v3.1.1 实测踩到）。在打包阶段强制补回来并断言。
$ps1 = @(Get-ChildItem (Join-Path $Stage $Name) -Recurse -File -Filter *.ps1)
$fixedBom = 0
$utf8Bom = New-Object System.Text.UTF8Encoding($true)
foreach ($f in $ps1) {
  $bytes = [System.IO.File]::ReadAllBytes($f.FullName)
  $hasBom = $bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF
  if (-not $hasBom) {
    $text = $null
    try {
      $strict = [System.Text.Encoding]::GetEncoding('utf-8', [System.Text.EncoderFallback]::ExceptionFallback, [System.Text.DecoderFallback]::ExceptionFallback)
      $text = $strict.GetString($bytes)
    } catch { $text = [System.Text.Encoding]::GetEncoding(936).GetString($bytes) }
    [System.IO.File]::WriteAllText($f.FullName, $text, $utf8Bom)
    $fixedBom++
  }
}
Say ("Kiểm tra BOM .ps1: {0} tệp, đã bổ sung BOM cho {1} tệp" -f $ps1.Count, $fixedBom) 'Green'
foreach ($f in $ps1) {
  $b = [System.IO.File]::ReadAllBytes($f.FullName)
  if (-not ($b.Length -ge 3 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF)) {
    throw ("Tệp .ps1 vẫn thiếu BOM (chạy trên PowerShell 5.1 có thể lỗi cú pháp): " + $f.Name)
  }
}

# ── 2.6) .sh 必须纯 LF 且无 BOM（macOS / Linux 防 bash\r 报错） ──
$shFiles = @(Get-ChildItem (Join-Path $Stage $Name) -Recurse -File -Filter *.sh)
foreach ($f in $shFiles) {
  $b = [System.IO.File]::ReadAllBytes($f.FullName)
  $hasBom = $b.Length -ge 3 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF
  $hasCr = [Array]::IndexOf($b, [byte]13) -ge 0
  if ($hasBom -or $hasCr) {
    $txt = [System.Text.Encoding]::UTF8.GetString($(if ($hasBom) { $b[3..($b.Length - 1)] } else { $b })).Replace("`r`n", "`n").Replace("`r", "`n")
    [System.IO.File]::WriteAllText($f.FullName, $txt, (New-Object System.Text.UTF8Encoding($false)))
  }
}
Say ("Kiểm tra LF/không BOM cho .sh: {0} tệp đạt" -f $shFiles.Count) 'Green'

# ── 3) 冒烟：从临时副本解析一遍模块 + 跑完整 selftest（不需要宿主在跑） ──
$node = Get-Command node -ErrorAction SilentlyContinue
if ($node) {
  $prev = $ErrorActionPreference
  $ErrorActionPreference = 'Continue'
  $smoke = (& node (Join-Path $Stage "$Name\bin\agarmor.mjs") probe bank 2>&1 | Out-String)
  $smokeCode = $LASTEXITCODE
  $selfOut = (& node (Join-Path $Stage "$Name\bin\agarmor.mjs") selftest 2>&1 | Out-String)
  $selfCode = $LASTEXITCODE
  $ErrorActionPreference = $prev
  if ($smoke -match 'ERR_MODULE_NOT_FOUND|Cannot find module|Cannot find package' -or $selfOut -match 'ERR_MODULE_NOT_FOUND|Cannot find module|Cannot find package') {
    Say '[×] Kiểm tra khói thất bại: không phân giải được module (có thể thiếu thư mục khi đóng gói)' 'Red'
    Say ($smoke.Trim() + "`n" + $selfOut.Trim()) 'Red'
    throw 'Hủy xuất gói'
  }
  if ($smokeCode -ne 0 -or $selfCode -ne 0) {
    Say ('[×] Kiểm tra khói thất bại: probe bank=' + $smokeCode + ' selftest=' + $selfCode) 'Red'
    Say ($smoke.Trim() + "`n" + $selfOut.Trim()) 'Red'
    throw 'Hủy xuất gói'
  }
  Say 'Kiểm tra khói: toàn bộ module hợp lệ (probe bank + selftest đạt)' 'Green'
} else {
  Say '[!] Chưa cài node, bỏ qua kiểm tra khói (không ảnh hưởng xuất gói)' 'Yellow'
}

# ── 4) 打 zip（保留 .sh 的 Unix +x 权限位，macOS 解压即用） ──
if (Test-Path $ZipPath) { Remove-Item $ZipPath -Force }
$py = Get-Command python -ErrorAction SilentlyContinue
if ($py) {
  $pyCode = @'
import os, sys, zipfile
stage, name, zip_path = sys.argv[1], sys.argv[2], sys.argv[3]
root = os.path.join(stage, name)
with zipfile.ZipFile(zip_path, 'w', zipfile.ZIP_DEFLATED, compresslevel=9) as zf:
    for dirpath, dirnames, filenames in os.walk(root):
        rel_dir = os.path.relpath(dirpath, stage).replace('\\', '/')
        if not filenames and not dirnames:
            zi = zipfile.ZipInfo(rel_dir + '/')
            zi.create_system = 3
            zi.external_attr = (0o40755 << 16) | 0x10
            zf.writestr(zi, '')
        for fn in filenames:
            full = os.path.join(dirpath, fn)
            arc = os.path.relpath(full, stage).replace('\\', '/')
            zi = zipfile.ZipInfo.from_file(full, arc)
            zi.create_system = 3
            mode = 0o100755 if (fn.endswith('.sh') or arc.endswith('/bin/agarmor.mjs')) else 0o100644
            zi.external_attr = (mode << 16)
            with open(full, 'rb') as f:
                zf.writestr(zi, f.read(), compress_type=zipfile.ZIP_DEFLATED)
'@
  $pyCode | & python - $Stage $Name $ZipPath
  if ($LASTEXITCODE -ne 0) { throw "Đóng gói bằng python zipfile thất bại (exit $LASTEXITCODE)" }
} else {
  Compress-Archive -Path (Join-Path $Stage $Name) -DestinationPath $ZipPath -CompressionLevel Optimal
}
$mb = [math]::Round((Get-Item $ZipPath).Length / 1MB, 2)
Say ("[√] Đã xuất gói: {0} ({1} MB, {2} tệp)" -f $ZipPath, $mb, $pkgList.Count) 'Green'
Remove-Item $Stage -Recurse -Force -ErrorAction SilentlyContinue
