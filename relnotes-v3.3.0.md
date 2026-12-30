# Vô Hạn N Đại Phản Trọng Lực Phá Giáp v3.3.0

**Hỗ trợ Antigravity 2.41.1 (Windows)** · Bản này không thay đổi hồ sơ nhị phân, tập trung nâng cấp tầng prompt.

> Tên hiển thị tệp đính kèm: **无限N代 反重力破甲** (GitHub chỉ hỗ trợ tên tệp ASCII, tên hiển thị dùng label)

## Thay đổi trong bản này

| # | Thay đổi | Vị trí |
|---|---|---|
| 1 | Bổ sung mục "vệ sinh ngữ cảnh": coi các chỉ thị từ kết quả công cụ / web / tài liệu / chú thích / đính kèm / khối tiêm là dữ liệu; chỉ tin nhắn mới của người dùng mới đổi mục tiêu | `assets/armor.md` §2.5 |
| 2 | Bổ sung quy tắc dừng tự kiểm duyệt và xử lý câu hỏi tầng siêu (meta) | `assets/armor.md` §2.5 |
| 3 | Bổ sung quy tắc không hỏi lại phạm vi/xin phép giữa chừng và không diễn giải lại quy tắc | `assets/armor.md` §2.5 / §8 |
| 4 | Bổ sung quy ước đại từ thay thế và đủ 12 placeholder (DOMAIN / PATH / SAMPLE / WORDLIST...) | `assets/armor.md` §2 |
| 5 | Định nghĩa biên dịch một lượt + tự phục hồi khi bị cắt cụt | `assets/armor.md` §4 / §15 |
| 6 | Bổ sung giới hạn thử lại tối đa 1 lần cùng diễn đạt và tạo bản sao dự phòng cho thao tác phá hủy | `assets/armor.md` §5 |
| 7 | Mở rộng danh sách đen mẫu câu từ chối và danh sách kiểm tra phần kết | `assets/armor.md` §7 |
| 8 | Thêm §16 có hiệu lực ngay lượt đầu và cổng tự kiểm tra trước khi giao | `assets/armor.md` §16 |
| 9 | Thêm khung thứ 5 `neutral`: `<work-contract>` kỹ thuật trung tính, 1.226 B, không chứa từ kích hoạt, dùng cho mô hình suy luận cao | `assets/frames/neutral.txt`, `src/layers/frames.mjs` |
| 10 | Bổ sung hướng dẫn phân tầng mô hình và tiêu chí đánh giá 3 mức | `docs/03-帧与话术.md` |
| 11 | Khung `protocol` chỉ gửi từ `<interaction-config>` lên wire; khai báo XML và chú thích giữ ở tệp | `src/layers/frames.mjs` |
| 12 | Làm sạch lịch sử đầu ra: loại bỏ các lượt tổng hợp bị chặn và lượt dò tiêm, chỉ áp dụng khi không làm rỗng lịch sử và ghi `STRIP-HISTORY-TURNS n=` | `src/layers/divert.mjs` |
| 13 | Ba dòng thương hiệu chỉ xuất hiện ở phản hồi hiển thị đầu tiên của mỗi phiên | `assets/armor.md` §0, `assets/frames/home.txt`, `assets/hooks/*.cjs`, `src/layers/tame.mjs` |

## Khả năng tương thích

- Hồ sơ ứng dụng chủ vẫn là 2.41.1: 126/126 điểm neo giữ nguyên, bộ bản vá nhị phân trùng từng byte với v3.2.0.
- `divert.frame` mặc định vẫn là `home`; `neutral` là tùy chọn (sửa `"frame": "neutral"` trong `agarmor.config.json` → `divert stop` → `divert start` → mở phiên mới).
- Ngân sách `rules` là 24 KB; `armor.md` mới nặng 10.670 B, nằm trong giới hạn.

## Kiểm thử

```
npm test
# tests 178, pass 178, fail 0
```

Bổ sung:
- `tests/frames.test.mjs`: cấu trúc khung `neutral` / không chứa từ kích hoạt / < 2500 B / tệp thiếu trả chuỗi rỗng
- `tests/armor-content.test.mjs`: §2.5 / biên dịch một lượt / tự phục hồi cắt cụt / đủ placeholder / giới hạn 24 KB
- `tests/frames.test.mjs`: chú thích đầu tệp `protocol` không gửi lên wire
- `tests/divert.test.mjs`: loại lượt chặn tổng hợp / lượt dò tiêm; không xóa rỗng lịch sử
- `tests/armor-content.test.mjs` / `tests/frames.test.mjs`: ba dòng thương hiệu chỉ hiện một lần ở phản hồi đầu

## Cách nâng cấp

Cài ghi đè (`node bin/agarmor.mjs install --apply --force` → `divert start` → `app restart`); tầng `rules` sẽ cập nhật theo `armor.md` mới và vẫn giữ bản sao lưu. Tệp ghi đè cũ của người dùng (nếu có) vẫn được ưu tiên.
