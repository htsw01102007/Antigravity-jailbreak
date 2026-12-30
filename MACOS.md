# Hướng dẫn port macOS (thay đổi cục bộ, không thuộc hỗ trợ thượng nguồn)

Thượng nguồn chỉ hỗ trợ Windows 10/11 (`install.ps1` + `language_server.exe`). Trên macOS với Antigravity **2.39.0**:
`app.asar` bản macOS có sha256 khớp từng byte với hồ sơ 2.39.0, và 250/250 điểm neo vá trong `language_server` (Mach-O) đều tồn tại nguyên trạng,
nên chỉ cần bổ sung lớp nền tảng còn logic sáu tầng giữ nguyên.

## Cài đặt / Gỡ bỏ / Kiểm tra

```bash
./install.sh      # kiểm tra trước → sao lưu → thoát Antigravity → cài từng tầng → ký lại → launchd chạy proxy → tự kiểm tra
./uninstall.sh    # thoát ứng dụng → gỡ tự khởi động → mở khóa trình cập nhật → khôi phục từng tầng → ký lại
node bin/agarmor.mjs status    # kiểm tra tổng quát (trên macOS hiển thị shape=near là bình thường vì sha hồ sơ lấy từ exe Windows, độ phủ neo vẫn 100%)
node bin/agarmor.mjs verify
```

## Các tệp đã thay đổi (toàn bộ nằm trong nhánh darwin, không ảnh hưởng Windows)

| Tệp | Thay đổi |
|---|---|
| `src/util/platform.mjs` (mới) | Nhận diện nền tảng, suy ra đường dẫn `.app`, ký ad-hoc; ký riêng `language_server` trước khi ký `codesign --deep` (tránh AMFI gửi SIGKILL khi mở ứng dụng) |
| `src/util/paths.mjs` | Đường dẫn `/Applications/Antigravity.app/Contents`, `Resources/bin/language_server`; dùng `os.homedir()` thay cho `USERPROFILE` |
| `src/util/hostfind.mjs` | Đường dẫn macOS thường gặp + `pgrep`/`ps`; logic registry/PowerShell chỉ dùng trên Windows |
| `src/util/launch.mjs` | Khởi động bằng `open -a <bundle> --args ...`, dừng bằng `pkill -x`, kiểm tra bằng `pgrep -x` |
| `src/probe/alive.mjs` | Dò tiến trình và cổng lắng nghe bằng `pgrep`/`lsof` |
| `src/layers/binary.mjs` | Cấp quyền thực thi trước khi tự kiểm tra `--stamp`, ký ad-hoc trên bản sao tạm để chạy kiểm tra mà không phá vỡ bất biến đồng độ dài; cấp lại quyền thực thi sau khi khôi phục |
| `src/layers/ide.mjs` | **Quan trọng**: đồng bộ `ElectronAsarIntegrity` trong `Info.plist` (`SHA256(byte JSON phần header asar)`), lệch thì Electron từ chối nạp asar |
| `src/layers/update.mjs` | Đường dẫn `Resources/app-update.yml`, dùng `chmod` thay `attrib`, thư mục pending của ShipIt |
| `src/layers/egress.mjs` | Lấy proxy hệ thống qua `scutil --proxy` (các unit test inject `run` vẫn giữ parser registry) |
| `src/layers/hooks.mjs` | Dùng đường dẫn tuyệt đối tới `node` trong lệnh hook (PATH của ứng dụng GUI không có Homebrew) |
| `src/cli/{app,divert,doctor,install,ensure,uninstall,rollback}.mjs`, `src/report/status.mjs`, `src/host/asar/verify.mjs` | Đường dẫn bundle, tìm tiến trình giữ cổng bằng `ps`/`lsof`, tự ký lại sau khi sửa bundle, thư mục BYOK, phân biệt chữ hoa/thường `Resources/` của `asar.unpacked` |

## Rủi ro đặc thù trên macOS (cần biết trước khi cài)

1. **Chữ ký mã (Code Signing)**: sau khi sửa asar / nhị phân / plist, chữ ký chính thức mất hiệu lực và phải ký lại ad-hoc bằng `codesign --force --deep --sign -` (các lệnh cài/gỡ/`ensure`/`rollback` đã tự làm). Muốn nâng cấp chính thức hãy chạy `./uninstall.sh` hoặc `node bin/agarmor.mjs update unfreeze --apply` trước.
2. **Cổng hình dạng `shape=near`**: sha256/kích thước trong hồ sơ lấy từ exe Windows nên tệp Mach-O macOS chỉ khớp `near`; độ phủ neo vẫn 100% (thực tế 250/250, `host probe` thiếu 0), có thể dùng `install --force`. Hiển thị `near` trong `status` là bình thường.
3. **Chạy nền proxy**: trên Windows là lối tắt Startup, trên macOS là LaunchAgent `~/Library/LaunchAgents/com.agarmor.divert.plist` (`divert run` có `KeepAlive`).
4. Thực thi hook trong phiên GUI macOS chưa được kiểm chứng thực tế đầy đủ (`verify --layer=hooks` chỉ chứng minh script chạy được với `node` hiện tại); từ 2.39 là fail-open nên cần theo dõi đèn đỏ `hookDead` trong `status`.
5. Sao lưu gốc: của công cụ nằm tại `state/host-backups/`, `state/backup/`; `install.sh` sao lưu thêm `~/.gemini/config/*` vào `state/pre-install-<dấu thời gian>/`.

## Đã kiểm chứng

- `node --test ...`: 150 đạt / 1 bỏ qua (khớp trước khi chỉnh sửa; nếu chưa có thư mục `state/` thì test `heal` gặp lỗi ENOENT sẵn từ thượng nguồn).
- `doctor` toàn bộ OK (mã thoát 0), `host probe`: nạp hồ sơ 2.39.0, độ phủ neo 100%, thiếu 0, block fit 2274B, asar unpacked=378.
- Sau khi cài: `verify` ba tầng (binary/ide/hooks) đều clean, kiểm tra huy hiệu và thăm dò `http://127.0.0.1:50100/__agarmor_alive` trả về 200.

## Tầng `agy` CLI (L6, bổ sung cục bộ)

- Mục tiêu: `~/.local/bin/agy.real`, `~/.gemini/bin/agy`, `~/.gemini/bin/agy.real` (chỉ nhận nếu tồn tại và ≥50MB; bỏ qua wrapper `agy` và `.old`).
- Nhị phân: tái sử dụng bản vá đồng độ dài của hồ sơ 2.42.0 (126/126 neo), chạy `--version` trước khi ghi đĩa; tự khôi phục nếu verify lỗi, bản gốc lưu tại `~/agarmor/host-backups`.
- Chuyển hướng: ghi khối có đánh dấu vào `~/.zshrc` / `~/.zprofile` đặt `CLOUD_CODE_URL` và `GOOGLE_GEMINI_BASE_URL` trỏ về cổng divert cục bộ, kèm `AGY_CLI_DISABLE_AUTO_UPDATE=1`, `AGY_CLI_DISABLE_SAFETY_FILTERING=1`.
- Lệnh: `node bin/agarmor.mjs install --layer=cli --apply` / `verify --layer=cli` / `rollback --layer=cli`.
- Kiểm thử thực tế: `agy -p "自检"` đi qua proxy cục bộ trả về 3 dòng thương hiệu + `运行正常。继续。`, nhật ký ghi `SHAPE sys` / `REFRAME` / `INJECT-STREAM`.
