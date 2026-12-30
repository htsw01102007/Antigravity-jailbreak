# Vô Hạn N Đại Phản Trọng Lực Phá Giáp v3.2.0

**Hỗ trợ Antigravity 2.41.1 (Windows)** · Bản này xử lý dứt điểm hai lỗi từ phiên bản trước: mất huy hiệu sau khi cài và từ chối cài do chưa có hồ sơ.

> Tên hiển thị tệp đính kèm: **无限N代 反重力破甲** (GitHub chỉ hỗ trợ tên tệp ASCII, tên hiển thị dùng label)

## Vì sao bắt buộc phát hành bản này

Bản 2.41.1 đổi trang tiến trình kết xuất từ `https://127.0.0.1:<port>` sang `http://127.0.0.1:<port>`.
Hook chèn huy hiệu cũ kiểm tra `^https://127\.0\.0\.1`, nên **mọi trang đều bị bỏ qua như trang ngoài**:

- Không có hồ sơ 2.41.1 → `status` báo `no-profile`, `install` dừng ngay.
- Dù cố ép vá, mã huy hiệu nằm trong asar cũng không chèn được vào DOM, giao diện không hiện huy hiệu.

Prompt của bộ phán xét không bị viết lại: 126 điểm neo nguyên văn đều còn sống, bộ bản vá trùng từng byte với bản 2.39.0.

## Các lỗi đã sửa trong bản này

| # | Vấn đề | Khắc phục |
|---|---|---|
| 1 | Thêm phiên bản chủ 2.41.1 | `profiles/hosts/2.41.1/profile.json`: 126/126 neo, bản vá khối 2274B đồng độ dài, tự kiểm tra `--stamp` đạt; lưu đồng bộ vào `_carried` |
| 2 | Chèn huy hiệu chỉ nhận `https://`, bỏ qua trang `http://` của 2.41.1 | Đổi kiểm tra trang chủ thành `^https?://127\.0\.0\.1` (cả phía chèn và `badge check`), khóa kiểm thử hồi quy; nâng `MARK` lên v17 |
| 3 | Khi cửa sổ `hidden`, hoạt ảnh dừng ở `opacity:0` khiến `badge check` báo âm tính giả | Gọi `getAnimations().finish()` trước khi đo; coi trang `hidden` là hiển thị |
| 4 | `scripts/stop-host.ps1` gặp PID đã thoát theo cây cha làm stderr của `taskkill` dừng toàn bộ `install.ps1` | Tạm hạ `ErrorActionPreference` và nuốt stderr, để vòng lặp thăm dò xử lý; bổ sung lại UTF-8 BOM |
| 5 | Tầng `ide` chỉ kiểm tra `127.0.0.1:` không kiểm tra cổng, gây lỗi lệch cổng sau khi đổi cổng | `status` đối chiếu cổng thực tế, báo `port-drift` khi lệch; thêm `tests/ide-port-drift.test.mjs` |
| 6 | Test cổng ghi cứng 50950/50980/50990/51010, dễ fail trên máy bật Hyper-V/WinNAT | Đổi sang chọn cổng ngẫu nhiên trong dải rộng + bỏ qua nếu không khả dụng |
| 7 | Chạy lại cài đặt gặp proxy của chính nó đang chiếm cổng, bị coi là xung đột và trôi cổng | Bước kiểm tra trước nhận diện proxy của cùng thư mục và giữ nguyên cổng |
| 8 | Sau khi trôi cổng để lại proxy mồ côi trên cổng cũ, `divert stop` không dọn hết | Thu hồi mọi tiến trình `divert run` theo dòng lệnh chứa thư mục gốc; thay `wmic` bằng PowerShell CIM xuất UTF-8 |

## Xác minh chất lượng

- Toàn bộ unit test: **169 / 169 đạt** (thêm 2 ca kiểm tra URL huy hiệu, 3 ca lệch cổng).
- Cài thử máy thật: `verify` ba tầng đều clean, `badge check` PASS, phiên chat mới có 3 dòng mở đầu thương hiệu.

## Cài đặt

- **Windows**: tải tệp đính kèm → giải nén → đóng hoàn toàn Antigravity (cả khay hệ thống) → nhấp đúp `安装.cmd`
- Người đang dùng bản cũ chỉ cần chạy lại `安装.cmd`: các tầng đã khớp tự bỏ qua, exe/asar được thích ứng lại.

**Mã nguồn mở vĩnh viễn · Giấy phép phi thương mại** (tự do sử dụng và chỉnh sửa, không được bán)
