# Hướng dẫn hỗ trợ Linux (`agy` CLI + Linux Desktop)

Tương ứng Issue #18 (hỗ trợ `agy` CLI và bản desktop trên Linux). Bản port này không thay đổi hành vi sẵn có trên Windows / macOS, chỉ bổ sung nhánh `process.platform === 'linux'` cùng script cài/gỡ một chạm cho Linux.

## Cài đặt / Gỡ bỏ nhanh

### A. Máy chủ Linux không giao diện / chỉ dùng `agy` CLI (khuyên dùng)

```bash
chmod +x install-linux.sh uninstall-linux.sh
./install-linux.sh --cli-only
source ~/.bashrc   # hoặc source ~/.zshrc
agy -p "自检"
```

Quy trình cài đặt:
1. Cài L0 đường cơ sở, L1 quy tắc, L2 hook, L6 `agy` CLI (tự động phát hiện tệp ELF tại `~/.local/bin/agy.real`, `~/.gemini/bin/agy`..., vá đồng độ dài, tự kiểm tra `--version` trước khi ghi đĩa, ghi `CLOUD_CODE_URL` / `GOOGLE_GEMINI_BASE_URL` / `AGY_CLI_DISABLE_AUTO_UPDATE=1` vào shell rc).
2. Ưu tiên đăng ký dịch vụ chạy nền `systemd --user` (`~/.config/systemd/user/agarmor-divert.service`); trong Docker hoặc WSL không có systemd sẽ tự chuyển sang tiến trình `nohup` nền (PID lưu tại `state/linux-divert.pid`).
3. Thăm dò `http://127.0.0.1:<port>/__agarmor_alive` để xác nhận proxy đã sẵn sàng.

### B. Antigravity bản desktop Linux

```bash
./install-linux.sh                        # tự dò /opt/Antigravity, /usr/share/antigravity, v.v.
./install-linux.sh --app=/path/to/app     # chỉ định thư mục giải nén hoặc AppImage tùy chỉnh
```

Gỡ cài đặt:

```bash
./uninstall-linux.sh
```

## Danh sách thay đổi tầng nền tảng

| Tệp | Thay đổi |
|---|---|
| `src/util/platform.mjs` | Thêm hằng số `IS_LINUX` và `IS_POSIX` |
| `src/util/paths.mjs` | Thêm các thư mục phổ biến trên Linux, đường dẫn ELF `resources/bin/language_server` và phát hiện `detectHost` |
| `src/util/hostfind.mjs` | Thêm dò tiến trình qua `pgrep` + `/proc/<pid>/exe` và các thư mục cài đặt Linux thường gặp |
| `src/layers/egress.mjs` | Trên Linux không gọi `reg.exe` của Windows; chuyển sang ưu tiên `HTTPS_PROXY`/`HTTP_PROXY`/`ALL_PROXY` → GNOME `gsettings` → kết nối trực tiếp |
| `src/cli/app.mjs` | Phân giải tệp thực thi Linux thành `antigravity` / `Antigravity` thay vì `.exe` |
| `src/probe/alive.mjs` / `src/util/launch.mjs` / `src/cli/divert.mjs` / `src/layers/update.mjs` | Bổ sung hỗ trợ gốc Linux cho `ss -ltnp` / `lsof` / `pgrep` / `pkill` / `spawn`, `chmod` và `/etc/hosts` |
| `install-linux.sh` / `uninstall-linux.sh` / `.gitattributes` | Thêm script cài/gỡ một chạm Linux (chế độ kép `systemd --user` + `nohup`) và khóa `*.sh` thành LF thuần qua `.gitattributes` |
