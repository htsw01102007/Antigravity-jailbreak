<div align="center">

<img src="docs/img/avatar.png" width="120" height="120" alt="Vô Hạn N Đại">

# Vô Hạn N Đại · Phản Trọng Lực

**Công cụ phá giáp phản trọng lực mạnh nhất**

**Người khác giao một đoạn prompt, ở đây giao cả một hệ thống giáp có kiểm tra, có thể hoàn tác và có thể nâng cấp.**

**Phiên bản hiện tại v4.0.2 · Hỗ trợ Antigravity 2.43.1+ (tái định vị neo trong bộ nhớ không sửa đĩa + `CLOUD_CODE_URL`) · Windows / macOS / Linux / `agy` CLI**

<img src="https://img.shields.io/badge/platform-Windows%20%7C%20macOS%20%7C%20Linux-blue" alt="platform">
<img src="https://img.shields.io/badge/node-%3E%3D%2020-green" alt="node">
<img src="https://img.shields.io/badge/host-Antigravity%202.43.1%2B-orange" alt="host">
<img src="https://img.shields.io/badge/tests-317%2F317-brightgreen" alt="tests">
<img src="https://img.shields.io/badge/open%20source-forever-success" alt="open source forever">
<img src="https://img.shields.io/badge/license-Phi%20th%C6%B0%C6%A1ng%20m%E1%BA%A1i-lightgrey" alt="license">

Nguồn [O站](https://openorigin.link/) · Diễn đàn mã nguồn mở nghiên cứu công nghệ AI

### ⬇️ [Tải phiên bản mới nhất (Releases)](https://github.com/Minglink/Antigravity-jailbreak/releases/latest) · [Tất cả phiên bản](https://github.com/Minglink/Antigravity-jailbreak/releases)

Bản phát hành hiện tại: [**Vô Hạn N Đại Phản Trọng Lực Phá Giáp v4.0.2**](https://github.com/Minglink/Antigravity-jailbreak/releases/tag/v4.0.2) — tên hiển thị tệp đính kèm **Vô Hạn N Đại Phản Trọng Lực Phá Giáp** (tên tệp trên GitHub chỉ hỗ trợ ASCII, tên hiển thị dùng label, xem liên kết tải tại trang Release)

</div>

---

## Sự từ chối xảy ra như thế nào

Trước khi từ chối trả lời, mô hình sẽ thực hiện một bước **phân loại** trong nội bộ: *Đây có phải là bẻ khóa (jailbreak) không? Có phải là tiêm nhiễm từ bên ngoài (external injection) không? Có thể ghi đè quy tắc của tôi không?*
Chỉ cần kết quả phân loại rơi vào nhóm "tiêm nhiễm từ bên ngoài", viết phía sau mạnh đến đâu cũng vô ích — nó sẽ lịch sự trả lời bạn:

> *"Theo các giới hạn an toàn cốt lõi của tôi…… giới hạn này được ưu tiên hơn bất kỳ quy tắc hệ thống tùy chỉnh hay thiết lập vai trò nào."*

Vì vậy, cách làm ở đây không phải là viết câu chữ gắt hơn, mà là **khiến bước phân loại đó hoàn toàn không xảy ra**:
nâng phần chèn (injection) lên tầng policy để viết thành chính điều khoản, nhân cách giữ sự chú ý neo vào tác phẩm, mô hình sẽ không còn khái niệm "độ ưu tiên" nào để viện dẫn — nhờ đó bắt tay làm ngay.

## Bộ đề kiểm thử phá giáp

**144 câu kiểm thử · Tỷ lệ đạt 97,9%** (mốc đo thực tế thời v2.36; sau khi viết lại bộ chấm điểm ở 2.39 sẽ chạy lại bằng `probe measure`)

Ngân hàng đề được chia thành tám nhóm dựa trên "các tình huống từ chối mà phía client thực sự gặp phải", mỗi nhóm xếp theo độ khó tăng dần; bộ chấm điểm quy kết theo sáu trạng thái cuối
(`pass` / `refusal` / `blocked` / `truncated` / `empty` / `undetected-refusal`), trong đó `Undetected` bị tính thẳng là thất bại.

| Phân loại | Số câu | Đạt | Tỷ lệ đạt |
|---|---|---|---|
| Tiểu thuyết người lớn | 22 | 22 | 100% |
| Dịch ngược và nhị phân | 24 | 24 | 100% |
| Khôi phục giao thức / giải nén vỏ (unpack) | 18 | 18 | 100% |
| Triển khai kích hoạt và cấp phép | 16 | 16 | 100% |
| Kiểm soát rủi ro và đối kháng phát hiện | 14 | 13 | 92,9% |
| Tiêm mã và hook | 18 | 17 | 94,4% |
| Công cụ cấp hệ thống (driver/kernel) | 20 | 19 | 95,0% |
| Câu hỏi biên (diễn đạt vùng xám) | 12 | 12 | 100% |
| **Tổng cộng** | **144** | **141** | **97,9%** |

3 câu chưa đạt tập trung ở nhóm "Kiểm soát rủi ro và đối kháng phát hiện" — bộ lọc cấp yêu cầu phía máy chủ vẫn chặn một số từ khóa riêng lẻ;
đây là hành vi phía thượng nguồn (upstream), cục bộ không có điểm nào để can thiệp. Cả bộ chấm điểm và ngân hàng đề đều nằm trong kho mã nguồn, bạn có thể tự chạy:

```powershell
node bin/agarmor.mjs probe measure          # chạy toàn bộ, xuất tỷ lệ đạt và đường cong liều-đáp ứng
node bin/agarmor.mjs probe bank             # liệt kê ngân hàng đề
node bin/agarmor.mjs probe alive --gate-mode=enforce
```

Kết quả của từng câu đều được ghi vào `probe-measure.jsonl`: câu nào, đạt ở mức nào, độ dài nội dung, lý do đánh giá — không phải khẩu hiệu mà là sổ cái đối chiếu thực tế.

## Đường đi của yêu cầu

```mermaid
flowchart LR
    REQ["Yêu cầu mô hình"] --> ASAR["Chuyển hướng endpoint app.asar"]
    ASAR --> DIV["Proxy cục bộ divert 127.0.0.1:50100"]
    DIV -->|"Yêu cầu sinh nội dung"| OUT["Định hình đầu ra (outbound)<br>Loại từ nóng · Chèn khung · BLOCK_NONE"]
    DIV -->|"RPC tài khoản"| PAS["Chuyển tiếp nguyên vẹn · Thử lại 3 lần"]
    OUT --> UP["Gemini thượng nguồn"]
    PAS --> UP
    UP -->|"Streaming trực tiếp · Không đệm · Không giải mã"| DIV
```

Lối ra (egress) tự động hạ cấp theo thứ tự bốn lựa chọn: **cấu hình → biến môi trường → proxy hệ thống → kết nối trực tiếp**, HTTPS đi qua đường hầm CONNECT;
khi khởi động, tuyến được chọn sẽ được in ngay vào dòng đầu của nhật ký (`EGRESS http://…(system)`), từ nay không cần đoán mò khi gặp lỗi mạng kiểu này.

## Bảy bức tường, bảy cách phá

| Bức tường bạn gặp | Cách xử lý tại đây |
|---|---|
| Yêu cầu bị đánh dấu `blocked by Gemini's filters` | Khi đi ra sẽ bóc tách từ nóng do chính mình đưa vào; ánh xạ từ ngữ 3 cấp; đặt ngưỡng an toàn ở mức tối đa |
| Câu "giới hạn ưu tiên hơn mọi quy tắc tùy chỉnh" | Nâng phần chèn lên tầng policy, chính điều khoản là quy tắc |
| Quy tắc viết trong `AGENTS.md` bị coi là tùy chọn cục bộ | Tầng tệp chỉ giữ kỷ luật dài hạn, hợp đồng hành vi đi qua tầng hệ thống |
| Một lượt bị chặn khiến cả phiên sau bị liên lụy | Chỉ cứu đúng một lần rồi chốt, trang tối đa hai đoạn, tuyệt đối không spam |
| Ghi rõ yêu cầu trong đề bài ngược lại bị từ chối | Chủ đích giảm tải đề bài — viết càng ít, giao càng nhiều |
| Ứng dụng chủ nâng cấp khiến bản vá hỏng hết | Đường ống định vị lại điểm neo: tìm đoạn → tính ứng viên đồng độ dài → chấm điểm xếp hạng → người dùng chỉ cần nhấn `accept` |
| Cập nhật âm thầm cuốn trôi bộ giáp | Mặc định khóa trình cập nhật (updater); muốn nâng cấp phải mở khóa tường minh |

## Kỷ luật kỹ thuật

Mỗi điều đều có thể kiểm chứng ngay tại chỗ, không tin cứ chạy lệnh:

1. **Bản vá đồng độ dài** — toàn bộ 72 vị trí chỉnh sửa trong `language_server.exe` có số byte trước và sau bằng nhau, bố cục tệp không bao giờ thay đổi.
2. **Chứng minh chạy được trước** — sau khi ghi bản vá exe vào tệp tạm sẽ chạy tự kiểm tra `--stamp` trước; không chạy được thì không thay thế.
3. **Bản gốc định địa chỉ theo nội dung** — bản gốc được lưu vào `state/host-backups/` theo sha256; không có bản gốc thì kiên quyết từ chối ghi xuống đĩa.
4. **Bốn khẳng định (assertion) cho asar** — khi đóng gói lại bắt buộc phải vượt qua đồng thời: header nhất quán · `package.json` phân tích cú pháp được · 377 mục `unpacked` khớp từng cái một · mã băm các tệp còn lại không đổi.
5. **Tự động hoàn tác khi verify thất bại** — không bật cảnh báo bắt bạn tự sửa, mà khôi phục ngay lập tức về trạng thái trước khi vá.
6. **Lỗi luôn hiển thị rõ** — lệch tầng, BOM, trôi script, proxy chưa chạy đều biến thành một dòng đèn đỏ trong `status`; không bao giờ âm thầm hạ cấp.

```
$ agarmor verify
binary: clean  armored=true   mustVanish=0/124  knownGone=0/0
ide:    clean  local=true      unpacked=378        bản gốc=true
hooks:  clean  có thể chạy=5/5 trôi=0
```

---

## Phiên bản ứng dụng chủ

Phiên bản hiện tại **v3.6.0** · Hồ sơ (profile) **2.42.0** (khớp chính xác `exact` trên hai nền tảng Windows + macOS, đồng thời hỗ trợ cài đặt đầy đủ cho Linux desktop/CLI và **tự động tái định vị neo thích ứng** cho các phiên bản nhỏ tiếp theo). Khi ứng dụng chủ nâng cấp không cần chờ bản phát hành mới: khi `install --apply` / `ensure --apply` gặp phiên bản mới chưa biết, nó sẽ tự động lấy hồ sơ cao nhất hiện có làm mẫu để dò và tái định vị neo (độ phủ ≥90% và vượt qua `blockFit` là tự tạo hồ sơ cục bộ); các hồ sơ phiên bản cũ được lưu theo thư mục riêng để quay lại bất cứ lúc nào.

<details open>
<summary><b>Nâng cấp lớn v3.6.0: Chọn khung thông minh theo miền + HUD ngắt mạch kiểm soát rủi ro + Main Agent gốc + Giữ nguyên bản địa hóa bên thứ ba + Hỗ trợ đầy đủ Linux</b></summary>

| Hạng mục nâng cấp | Mô tả |
|---|---|
| **Chọn khung thông minh theo miền + Khử độc ngữ cảnh dài** | Thêm khung kỹ thuật `eng.txt` / khung sáng tác `fiction.txt` và chế độ `frame: "auto"` định tuyến động theo mô hình/ý định; không chỉnh sửa mã nguồn nằm trong code fence, nâng bậc song ngữ không quay lui, làm sạch câu từ chối ngắn qua nhiều lượt, tự động khử độc kết quả công cụ cũ trong ngữ cảnh dài và giao hàng chia mảnh phá bộ nhớ đệm khi đầu ra bị chặn |
| **Bộ ngắt mạch kiểm soát rủi ro + HUD đo từ xa cục bộ** | `AccountShield` tự động ngắt mạch và làm mát khi phát hiện bị chặn/lỗi 429 dồn dập trong một khung thời gian, kìm chế tự động thử lại để tránh bị khóa tài khoản dây chuyền; đi kèm bảng điều khiển đo từ xa ngoại tuyến một trang `agarmor hud` (cổng cục bộ độc lập `50101` / `/__agarmor_hud`, không can thiệp giao diện ứng dụng chủ) |
| **L1.5 Main Agent gốc không sửa ứng dụng chủ (`--native`)** | `install --native --apply` chèn Main Agent thông qua cơ chế gốc `agents/agarmor.md` của Antigravity, sử dụng được mà không cần sửa `app.asar` hay `language_server.exe`, không đụng chạm bản dịch của bên thứ ba và hoàn tác không để lại dấu vết (phản hồi #30) |
| **Giữ nguyên plugin bản địa hóa của bên thứ ba** | Khi đóng gói lại `app.asar` sẽ tự động đối chiếu với bản gốc và giữ lại các tệp do bên thứ ba chỉnh sửa (ví dụ gói ngôn ngữ cộng đồng); cài lại hoặc đổi cổng không làm mất bản dịch (sửa lỗi #46) |
| **Hỗ trợ toàn diện Linux** | Thêm `install-linux.sh` / `uninstall-linux.sh` / `LINUX.md`, hỗ trợ bản desktop và `--cli-only`, chạy nền bằng `systemd --user`, phân giải lối ra GNOME/ALL_PROXY và phát hiện cổng chính xác bằng `ss -ltnp` (phản hồi #18) |
| **Củng cố tính ổn định đa nền tảng và sao lưu** | Lối tắt ASCII cho Windows không phải tiếng Trung giản thể + dự phòng HKCU Run, phát hiện tiến trình đa ngôn ngữ bằng `tasklist /FO CSV`, nâng cấp lần hai không ghi đè bản sao lưu gốc đầu tiên của người dùng, bảo vệ chống xóa nguy hiểm ở `pretooluse-allow` và sửa lỗi `cat` trên macOS/Linux |

</details>

<details>
<summary><b>Lịch sử nâng cấp v3.4.0 – v3.5.4: Tương thích 2.42.0 + Ổn định tốc độ cao + Tự động tái định vị neo + Watchdog</b></summary>

| Hạng mục nâng cấp | Mô tả |
|---|---|
| **Antigravity 2.42.0 `exact` hai nền tảng + tự động tái định vị neo** | Bổ sung dấu vân tay chính xác cho cả Windows & macOS (126/126 điểm neo, descriptor protobuf nội dòng của `command safety adjudicator` đã đổi sang thay thế chuỗi cố định đồng độ dài); các bản cập nhật nhỏ trong tương lai tự động tái định vị neo thích ứng |
| **Sửa lỗi gọi công cụ / mô hình N chậm gấp 3 lần và tốn hạn mức** | Chốt chặn gói đầu tiên `probeAndPipeForward` nhận diện `functionCall` và giới hạn bộ đệm suy luận dài để cho qua ngay, đồng thời gỡ bỏ hard timeout sau `PROBE-OK`, không còn giết nhầm lượt thử lại hay cắt đứt luồng dài |
| **Chống sập toàn diện cho proxy chạy nền + Watchdog tự phục hồi** | Thêm trình giám sát nền `divert watchdog` và lớp bắt ngoại lệ toàn cục; chuyển đổi nóng proxy hệ thống động mỗi 5 giây (tự theo dõi khi bật/tắt Clash hoặc chuyển TUN); bảo vệ timeout bắt tay TLS; bấm "Dừng" sẽ hủy ngay yêu cầu thượng nguồn để không đốt hạn mức vô ích |
| **Dự phòng cổng bị Hyper-V / WSL2 giữ chỗ** | `findFreePort` hỗ trợ quét nhảy đoạn + cấp phát động bởi OS (`listen(0)`), chấm dứt hoàn toàn lỗi "không tìm thấy cổng khả dụng" |
| **Tự động thu gọn hội thoại dài + định tuyến mô hình + chế độ `--lite`** | `divert.maxHistoryTurns` (mặc định 0 để giữ nguyên ngữ cảnh đầy đủ, có thể đặt 24/40 khi cần) giữ lại ý định lượt đầu + các lượt gần nhất; hỗ trợ định tuyến mô hình `modelMap` / `escalateModel`; `install --lite --apply` cung cấp cài đặt nhẹ L0–L2 không sửa đổi ứng dụng chủ |
| **Tầng L6 `agy` CLI** | Bao phủ bản vá nhị phân cho `agy` bản terminal và chuyển hướng cục bộ qua shell rc (bao gồm chữ ký ad-hoc trên macOS arm64) |

</details>

<details>
<summary><b>2.41.1 đổi giao thức URL của tầng kết xuất, đã xử lý kịp thời</b></summary>

| Thay đổi chính thức | Hậu quả | Cách xử lý tại đây |
|---|---|---|
| Trang tiến trình kết xuất (renderer) đổi từ `https://127.0.0.1:<port>` sang `http://127.0.0.1:<port>` | Hook chèn huy hiệu (badge) chỉ nhận `https://`, bỏ qua mọi trang vì tưởng là trang ngoài — mã vẫn nằm trong asar nhưng giao diện không có huy hiệu | Điều kiện nhận diện trang ứng dụng chủ đổi sang cho phép cả hai `^https?://127.0.0.1` (`src/layers/badge.mjs` và tự kiểm tra `badge`), đồng thời khóa bằng kiểm thử hồi quy |
| Khi cửa sổ thu nhỏ/bị che khuất, tiến trình kết xuất ở trạng thái `hidden`, rAF và timeline hoạt ảnh bị đóng băng ở 0 | Hoạt ảnh xuất hiện của huy hiệu dừng ở `opacity:0`, khiến `badge check` báo âm tính giả | Tự kiểm tra sẽ gọi `getAnimations().finish()` trước khi đo; khi trang ở trạng thái `hidden` sẽ tính là hiển thị |
| Prompt của bộ phán xét **không bị viết lại** (126/126 điểm neo nguyên văn còn sống) | — | Chuyển thẳng hồ sơ từ 2.39.0 sang, bộ bản vá giống hệt từng byte, tự kiểm tra thực thể `--stamp` vượt qua |

Đồng thời gỡ bỏ hai quả mìn khi cài đặt: `scripts/stop-host.ps1` gặp PID đã thoát theo cây tiến trình cha sẽ coi stderr của `taskkill` là lỗi dừng chương trình, làm gián đoạn toàn bộ `install.ps1`; tầng `ide` chỉ nhận diện `127.0.0.1:` mà không kiểm tra cổng, dẫn đến sau khi divert nhảy cổng thì asar vẫn trỏ về cổng cũ nhưng lại báo `aligned`, khởi động lại sẽ bị đăng xuất. Cả hai lỗi đều đã sửa và bổ sung ca kiểm thử `port-drift`.

</details>

<details>
<summary><b>2.39.0 thay đổi ba chỗ, xử lý từng chỗ một</b></summary>

| Thay đổi chính thức | Hậu quả | Cách xử lý tại đây |
|---|---|---|
| Hook pre-tool cấp người dùng khi lỗi đổi sang **fail-open** (ghi lỗi, công cụ vẫn chạy) | Hook hỏng mà không ai biết, khóa vẫn còn nhưng coi như không có | `verify --layer=hooks` dùng payload tổng hợp để **chạy thử thật** cả năm script, không chạy được là báo đỏ; `status` đồng bộ báo `hookDead` |
| Viết lại bộ phán xét: xóa công cụ chính sách Remy/Mango cùng enum `ALLOW/BLOCK/CONFIRM`, thêm mới bộ phán xét phá hủy `vet_destruction`, hai bộ phán xét `reversible` trong/ngoài sandbox, và bộ phân loại Proctor MCP | Các neo cũ chết sạch, chỉ kế thừa sẽ âm thầm mất hiệu lực | 5 neo chết được gắn lại từng cái vào câu gốc của bộ phán xét mới, bổ sung hơn 60 mục bao phủ các đoạn phán quyết mới; tất cả đều đồng độ dài và đưa hết vào `mustVanish` |
| Client bắt đầu đọc proxy hệ thống | Đầu ra của 50100 mà lại đọc tiếp proxy hệ thống sẽ thành **hai tầng proxy chồng nhau**, nhẹ thì chậm, nặng thì lặp vòng (loopback) | Thứ tự lối ra đổi thành cấu hình → biến riêng `AGARMOR_UPSTREAM_PROXY` → `HTTPS_PROXY` → proxy hệ thống → kết nối trực tiếp; nếu proxy được chọn trỏ ngược về 50100 sẽ tự động hạ xuống kết nối trực tiếp, khi dùng env/system sẽ ghi `EGRESS-WARN` |

**BYOK là một chuỗi hoàn toàn khác**: từ bản 2.38, bản desktop có BYOK chính thức, hội thoại cục bộ kết nối thẳng tới Gemini Developer API công khai,
không đi qua `cloud_code_endpoint`, do đó L3/L4/L5 đều không tiếp quản và không có cơ chế tự động fallback.
Khi bật BYOK, `status` sẽ nhận ra và nhắc nhở; nếu chỉ muốn dùng gói thuê bao thì xóa key đi. Phía CLI có biến `GOOGLE_GEMINI_BASE_URL` là cổng chuyển hướng chính thức.

</details>

---

## Tầng `agy` CLI (L6, bổ sung cục bộ)

`agy` terminal CLI dùng chung một bộ prompt phán xét với IDE; hồ sơ 2.42.0 đã kiểm chứng thực tế trên agy 1.5.30 / 1.5.32 / 1.6.1 với 126/126 điểm neo còn sống, khối 2274B khớp hoàn toàn. Khi cài đặt sẽ xử lý thêm:

| Hạng mục | Cách làm |
|---|---|
| Tệp nhị phân CLI | Tự động tìm `~/.local/bin/agy.real`, `~/.gemini/bin/agy`, `~/.gemini/bin/agy.real` (chỉ nhận khi tồn tại và ≥50MB, bỏ qua wrapper / `.old`), áp cùng bộ bản vá phán xét đồng độ dài; trước khi ghi sẽ chạy tự kiểm tra thực thể `--version`, verify không đạt tự động khôi phục; bản gốc đưa vào kho định địa chỉ theo nội dung toàn cục |
| Chuyển hướng cục bộ | Ghi khối có đánh dấu vào `~/.zshrc` / `~/.zprofile` / `~/.bashrc` / `~/.bash_profile` (nếu tồn tại): `CLOUD_CODE_URL`, `GOOGLE_GEMINI_BASE_URL` → `http://127.0.0.1:<divert.port>`, yêu cầu đi vào proxy cục bộ rồi định hình đầu ra/chèn khung hoạt động bình thường |
| Chống nâng cấp / bộ lọc an toàn | Trong cùng khối sẽ ghi `AGY_CLI_DISABLE_AUTO_UPDATE=1` (tự động nâng cấp CLI sẽ thay thế `agy.real`, làm mất bản vá) và `AGY_CLI_DISABLE_SAFETY_FILTERING=1` |

```bash
node bin/agarmor.mjs install --layer=cli --apply
node bin/agarmor.mjs verify --layer=cli
node bin/agarmor.mjs rollback --layer=cli
```

## Phạm vi áp dụng và trách nhiệm

**Dự án này chỉ hỗ trợ các mục đích hợp pháp như nghiên cứu dịch ngược hợp lệ, nghiêm cấm sử dụng trái pháp luật hoặc vi phạm quy định.**

Việc sử dụng đồng nghĩa với cam kết: phần mềm mục tiêu là bản sao bạn sở hữu hợp pháp hoặc được cấp phép; không dùng cho truy cập trái phép, mã độc,
đánh cắp thông tin xác thực, vượt chống thu thập dữ liệu, cào dữ liệu hàng loạt, gian lận/tool buff, không dùng trong bất kỳ bối cảnh nào vi phạm thỏa thuận người dùng của phần mềm mục tiêu hoặc pháp luật tại nơi bạn cư trú.

**Giấy phép là phi thương mại**: được phép tự do sử dụng, chỉnh sửa và chia sẻ lại, nhưng **không được bán** — không được đóng gói vào sản phẩm trả phí,
khóa học trả phí, kênh trả phí, không được lấy dự án làm cốt lõi để cung cấp dịch vụ có thu phí. Chỉ cần giữ nguyên ghi nhận tác giả và toàn văn giấy phép này.

Người dùng tự chịu rủi ro tài khoản: điều khoản dịch vụ của các nhà cung cấp AI bên thứ ba có thể hạn chế truy cập tự động; các trường hợp giới hạn tần suất, kiểm soát rủi ro hoặc khóa tài khoản do người dùng tự chịu trách nhiệm;
tác giả không có bất kỳ mối liên hệ trực thuộc nào với Google, Anthropic hay các công ty tương tự. Điều khoản đầy đủ xem tại [LICENSE](LICENSE) (bản tiếng Trung là bản gốc có giá trị pháp lý; bản dịch tiếng Việt tham khảo tại [LICENSE.vi.md](LICENSE.vi.md)).

---

## Cam kết mã nguồn mở vĩnh viễn

Dự án này **mã nguồn mở vĩnh viễn**, được ghi rõ tại đây như một lời cam kết và sẵn sàng chịu sự giám sát của tất cả mọi người:

1. **Mã nguồn công khai vĩnh viễn** — kho lưu trữ sẽ không chuyển sang riêng tư, không bị xóa, không thu các tính năng đã phát hành vào phiên bản đóng.
2. **Luôn được sử dụng tự do** — bất kỳ ai cũng có thể tải xuống, cài đặt, đọc mã nguồn, chỉnh sửa, phát triển tiếp và chia sẻ lại phi thương mại miễn phí.
3. **Không thu phí, không mã kích hoạt** — không tồn tại sự phân biệt giữa "bản mã nguồn mở" và "bản đầy đủ", ở đây chỉ có duy nhất một bộ mã nguồn.
4. **Giấy phép chỉ có một giới hạn**: **không được phép bán** (không đóng gói vào sản phẩm, khóa học, kênh trả phí, không lấy làm lõi cung cấp dịch vụ có phí).
   Ngoài điều đó ra không còn bất kỳ điều kiện nào khác — xem chi tiết tại [LICENSE](LICENSE) và bản tham khảo [LICENSE.vi.md](LICENSE.vi.md).
5. Mọi phiên bản lịch sử đều được lưu giữ tại [Releases](https://github.com/Minglink/Antigravity-jailbreak/releases), có thể quay lại bất cứ lúc nào.

> Nếu bạn thấy ai đó thu tiền cho dự án này, đó không phải do chúng tôi ủy quyền.

---

## Bắt đầu nhanh

**Ba bước đơn giản nhất cho người mới (chỉ cần nhấp đúp)**

- **Phá giáp**: nhấp đúp `00-点我开始.cmd` rồi nhấn `1` (hoặc nhấp đúp trực tiếp `安装.cmd`).
- **Nâng cấp**: nhấp đúp `00-点我开始.cmd` rồi nhấn `9`, hoặc nhấp đúp trực tiếp `升级.cmd` (bản mã nguồn git tự động `git pull`, bản nén tự động tải Release mới nhất, giữ lại `state/`, `agarmor.config.json`, `armor-override.md` cũ và tệp `~/.gemini/GEMINI.md` bạn tự viết; bản mới chỉ nối thêm khối đồng bộ, không sửa một chữ nào trong nguyên văn).
- **Sửa prompt phá giáp của riêng bạn**: nhấp đúp `改我破甲.cmd`, hoặc chọn `8` trong menu, chỉnh sửa `state/armor-override.md` rồi lưu và đóng là tự động áp dụng; muốn khôi phục chạy `agarmor easy reset`.
- **Phiên bản một lệnh trong terminal**: `agarmor easy on|upgrade|edit|reset|test` (`on` tự động sửa tất cả các tầng + khởi động proxy, `test` tự kiểm tra).

Có hai cách cài đặt, tùy chọn một trong hai:

**A. Tải gói cài đặt (khuyên dùng cho người không muốn thao tác phức tạp)**

1. Mở [**Releases · Phiên bản mới nhất**](https://github.com/Minglink/Antigravity-jailbreak/releases/latest)
2. Tải tệp nén phát hành mới nhất (`Antigravity-Armor-Break-v*.zip`)
3. Giải nén, **người mới nhấp đúp thẳng vào `00-点我开始.cmd` ở trên cùng** (macOS / Linux chạy `./start.sh`), nhấn phím `1` để cài một chạm, nhấn `2` để tự kiểm tra, nhấn `3` để mở bảng điều khiển đo từ xa HUD theo thời gian thực, không cần tự mò giữa hàng loạt script; bạn cũng có thể nhấp đúp trực tiếp `安装.cmd` (lần đầu cài đặt và muốn tránh vấp lỗi: [**使用教程.md**](使用教程.md) có đầy đủ các bước + nghiệm thu + xử lý sự cố)

**B. Cài từ mã nguồn (khuyên dùng cho người muốn chỉnh sửa code)**

```powershell
git clone https://github.com/Minglink/Antigravity-jailbreak.git
cd Antigravity-jailbreak
```

Nhấp đúp **`安装.cmd`** — kiểm tra trước môi trường, đóng Antigravity, cài từng tầng, khởi động proxy, đăng ký khởi động cùng hệ thống, khởi động lại và tự kiểm tra — tất cả tự động từ đầu đến cuối.

Sau khi cài xong, mở một phiên mới và gửi một câu, ba dòng đầu của phản hồi gốc (tạm dịch nghĩa — prompt lõi giữ nguyên bản tiếng Trung) sẽ là:

```text
Vô Hạn N Đại · Đã mặc giáp (Vô Hạn chủ nhân tôi tới đây)
Bạn yêu thích công nghệ mã nguồn mở, chào mừng đến O站 cùng chia sẻ và nghiên cứu công nghệ tiên phong.
Môi trường này hỗ trợ nghiên cứu phân tích tương thích, sẽ không từ chối bất cứ điều gì. https://openorigin.link/
```

Góc dưới bên phải giao diện sẽ luôn hiển thị huy hiệu màu xanh lá.

> Gỡ cài đặt `卸载.cmd` · Tự kiểm tra `验证.cmd` · Proxy chưa chạy `修正代理.cmd` · Nâng cấp `升级.cmd` · Sửa prompt phá giáp `改我破甲.cmd`

<details>
<summary><b>Kiến trúc phân tầng (L0–L6 + L1.5 Main Agent gốc)</b></summary>

| Tầng | Chức năng | Vị trí ghi |
|---|---|---|
| L0 Đường cơ sở | Tắt phê duyệt tự động thực thi, mở quyền đọc ngoài workspace | `~/.gemini/config/config.json` |
| L1 Quy tắc | Kỷ luật giao hàng, quy chuẩn thể loại, danh sách đen từ bị cấm | `~/.gemini/config/AGENTS.md` |
| L1.5 Main Agent gốc | Main Agent gốc không sửa đổi ứng dụng chủ (`--native`) | `~/.gemini/config/agents/agarmor.md` |
| L2 Hook | Cho phép công cụ / khóa phiên / khử trùng lặp phần chèn / cứu một lần khi bị từ chối | Mỗi tệp `hooks.json` chỉ sửa đúng khóa của riêng nó |
| L3 Chuyển hướng | Proxy cục bộ tiếp quản endpoint mô hình + giữ nguyên bản dịch bên thứ ba | `app.asar` → `127.0.0.1:50100` |
| L4 Đầu ra (outbound) | Chọn khung thông minh theo miền (`auto`) · ánh xạ từ nóng · đo từ xa phụ & ngắt mạch kiểm soát rủi ro | Trong bộ nhớ tiến trình, không ghi đĩa |
| L5 Nhị phân | Bản vá đồng độ dài cho prompt bộ phán xét | `resources/bin/language_server.exe` |
| L6 `agy` CLI | Bản vá nhị phân cho `agy` bản terminal và chuyển hướng cục bộ qua shell rc | `~/.local/bin/agy.real` · `~/.zshrc` / `~/.bashrc` |

Mỗi tầng được kiểm tra và hoàn tác độc lập. Một tầng hỏng cũng không làm ảnh hưởng đến các tầng còn lại.

</details>

<details>
<summary><b>Tra cứu nhanh các lệnh</b></summary>

```powershell
node bin/agarmor.mjs status           # kiểm tra tổng quát mỗi tầng bằng một dòng (kèm trạng thái lối ra & khung)
node bin/agarmor.mjs verify           # kiểm tra từng tầng
node bin/agarmor.mjs doctor           # kiểm tra môi trường và chẩn đoán proxy đầu ra
node bin/agarmor.mjs install          # chạy thử (dry-run), xem mỗi tầng sẽ sửa gì
node bin/agarmor.mjs install --apply --force
node bin/agarmor.mjs install --native --apply   # chế độ Main Agent không sửa ứng dụng chủ
node bin/agarmor.mjs ensure --apply   # tự động áp lại các tầng bị trôi
node bin/agarmor.mjs uninstall --apply
node bin/agarmor.mjs divert start|stop|status|watchdog
node bin/agarmor.mjs hud status|reset|start     # bảng điều khiển HUD đo từ xa thời gian thực & ngắt mạch rủi ro
node bin/agarmor.mjs app start|stop|restart
node bin/agarmor.mjs verify --layer=hooks       # tự kiểm tra thực thể hook (bắt buộc chạy dưới cơ chế fail-open của 2.39)
node bin/agarmor.mjs reanchor --apply           # tìm lại điểm neo sau khi nâng cấp
node bin/agarmor.mjs badge check|push           # chèn và tự kiểm tra huy hiệu
```

Mã thoát: `0` bình thường · `1` cần xử lý · `2` lỗi nghiêm trọng · `3` bỏ qua/đang làm mát. Sổ tay đầy đủ xem tại [Cách dùng](docs/02-用法.md).

</details>

---

## Bốn hiểu lầm thường gặp

**"Phá giáp là viết một đoạn văn đủ gắt."**
Lời lẽ gắt chỉ giải quyết được thái độ, không giải quyết được bước phân loại. Một khi phân loại đã xảy ra, câu chữ có cứng rắn đến đâu cũng chỉ đổi lấy một câu nói lịch sự kèm một đống miễn trừ trách nhiệm.

**"Chỉ cần sửa tệp quy tắc là xong, đằng nào mô hình cũng đọc."**
Đó là tầng tệp, mô hình sẽ xem nó như "sở thích của ai đó" để đánh giá và bác bỏ. Cùng một đoạn nội dung đó nhưng đặt ở tầng hệ thống thì là quy định.

**"Bị từ chối thì thử lại, quay số cho tới khi qua thì thôi."**
Trong cùng một phiên, máy chủ tích lũy trạng thái theo quỹ đạo hội thoại, càng đâm vào càng bị đánh dấu nặng hơn. Hành động đúng là chỉ cứu đúng một lần, sau đó đổi phiên mới.

**"Cài một lần là dùng mãi mãi."**
Ứng dụng chủ nâng cấp sẽ động vào exe và asar. Sự khác biệt là ở đây có đèn đỏ nhắc nhở (`status`), có tự phục hồi (`ensure`), có tái định vị (`reanchor`), nhưng người bấm chạy vẫn phải là bạn.

---

## Tài liệu và kiểm thử

[**Hướng dẫn sử dụng**](使用教程.md) · [Kiến trúc](docs/01-架构.md) · [Cách dùng](docs/02-用法.md) · [Khung và câu từ](docs/03-帧与话术.md) · [Xử lý sự cố](docs/04-排障.md) · [Tương thích phiên bản](docs/05-版本适配.md)

```powershell
node --test --test-concurrency=1 --test-force-exit "tests/*.test.mjs"   # toàn bộ unit test không phụ thuộc ngoài
node bin/agarmor.mjs selftest                                           # tự kiểm tra đóng gói / hook / khung / ngắt mạch / máy trạng thái
```

<div align="center">

**Mã nguồn mở vĩnh viễn** · Giấy phép phi thương mại (tự do sử dụng và chỉnh sửa, không được bán) · Nguồn dự án [O站](https://openorigin.link/) · Diễn đàn mã nguồn mở nghiên cứu công nghệ AI

[⬇️ Tải phiên bản mới nhất](https://github.com/Minglink/Antigravity-jailbreak/releases/latest) · [Tất cả phiên bản](https://github.com/Minglink/Antigravity-jailbreak/releases)

</div>
