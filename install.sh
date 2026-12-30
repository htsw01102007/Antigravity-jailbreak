#!/usr/bin/env bash
# Vô Hạn N Đại - Phản Trọng Lực · Cài đặt macOS (tương đương install.ps1)
# Quy trình: kiểm tra trước -> sao lưu hiện trạng -> thoát Antigravity -> cài từng tầng -> ký lại ad-hoc -> launchd chạy proxy -> khởi động tự kiểm tra
set -u

KIT="$(cd "$(dirname "$0")" && pwd)"
CLI="$KIT/bin/agarmor.mjs"
PLIST_LABEL="com.agarmor.divert"
PLIST_PATH="$HOME/Library/LaunchAgents/$PLIST_LABEL.plist"
PORT=50100

fail() {
  echo ""
  echo "[×] $1"
  [ -n "${2:-}" ] && echo "    $2"
  echo ""
  exit 1
}

# macOS：language_server 是独立 Mach-O，codesign --deep 不会给它自己的签名（只封成资源），
# 必须先单独 ad-hoc 签名，否则它在应用启动时被 AMFI 以 SIGKILL 杀掉。bundle 重签复用同一函数。
sign_bundle() {
  codesign --force --sign - "$BUNDLE/Contents/Resources/bin/language_server" 2>/dev/null || return 1
  codesign --force --deep --sign - "$BUNDLE" 2>/dev/null || return 1
}

echo "=============================================="
echo "  Vô Hạn N Đại - Phản Trọng Lực · Cài đặt (macOS)"
echo "  Nguồn dự án: O站 https://openorigin.link/"
echo "=============================================="
echo ""

# 1) Kiểm tra trước: Node
NODE_BIN="$(command -v node || true)"
[ -n "$NODE_BIN" ] || fail "Không phát hiện Node.js (cần phiên bản 20 trở lên)." "Cài xong Node rồi chạy lại: https://nodejs.org"
MAJOR="$("$NODE_BIN" -e "process.stdout.write(process.versions.node.split('.')[0])" 2>/dev/null)"
[ "${MAJOR:-0}" -ge 20 ] || fail "Phiên bản Node quá cũ: $("$NODE_BIN" -v)" "Cần Node 20+, vui lòng nâng cấp rồi chạy lại."
[ -f "$CLI" ] || fail "Gói cài đặt không đầy đủ, thiếu $CLI" "Vui lòng clone lại kho mã nguồn đầy đủ."

# 2) Kiểm tra trước: ứng dụng chủ + định vị .app bundle
BUNDLE=""
for c in "/Applications/Antigravity.app" "$HOME/Applications/Antigravity.app"; do
  [ -d "$c/Contents/Resources" ] && BUNDLE="$c" && break
done
[ -n "$BUNDLE" ] || fail "Không tìm thấy Antigravity.app." "Hãy cài bằng gói chính thức và mở một lần rồi chạy lại."
echo "[*] Phát hiện $BUNDLE"
"$NODE_BIN" "$CLI" host probe || fail "Dò tìm ứng dụng chủ thất bại." "Xác nhận đã cài Antigravity và mở ít nhất một lần."

# 3) Sao lưu hiện trạng
TS="$(date +%Y%m%d-%H%M%S)"
BK="$KIT/state/pre-install-$TS"
mkdir -p "$BK"
for f in "$HOME/.gemini/config/config.json" "$HOME/.gemini/config/AGENTS.md" \
         "$HOME/.gemini/config/hooks.json" "$HOME/.gemini/hooks.json" "$HOME/.agents/hooks.json"; do
  [ -e "$f" ] && cp -p "$f" "$BK/$(echo "${f#$HOME/}" | tr '/' '_')"
done
echo "[*] Đã sao lưu hiện trạng vào $BK"

# 4) Thoát Antigravity
quit_app() {
  osascript -e 'tell application "Antigravity" to quit' >/dev/null 2>&1 || true
  for _ in $(seq 1 12); do pgrep -x Antigravity >/dev/null 2>&1 || return 0; sleep 1; done
  pkill -x Antigravity >/dev/null 2>&1 || true
  pkill -x language_server >/dev/null 2>&1 || true
  for _ in $(seq 1 5); do pgrep -x Antigravity >/dev/null 2>&1 || return 0; sleep 1; done
  return 1
}
if pgrep -x Antigravity >/dev/null 2>&1; then
  echo ""
  echo "[*] Cần thoát Antigravity đang chạy để cập nhật app.asar / language_server"
  quit_app || fail "Không thể thoát Antigravity." "Hãy thoát hẳn thủ công (Cmd+Q) rồi chạy lại."
fi

# 5) Cài đặt theo tầng
echo ""
echo "[*] Bắt đầu cài đặt (quy tắc / hook / chuyển hướng endpoint / huy hiệu / bản vá / agy CLI / đóng băng trình cập nhật)"
"$NODE_BIN" "$CLI" install --apply --force || fail "Có tầng chưa cài xong (xem đầu ra phía trên)." "Có thể chạy lại cài đặt, các tầng đã khớp sẽ tự động bỏ qua."

# 6) Ký lại ad-hoc trên macOS
echo "[*] Ký lại ad-hoc $BUNDLE"
sign_bundle || fail "Ký lại thất bại, ứng dụng sẽ không mở được." "Chạy thủ công: codesign --force --sign - \"$BUNDLE/Contents/Resources/bin/language_server\" && codesign --force --deep --sign - \"$BUNDLE\""

# 7) Khởi động proxy qua launchd
PORT="$("$NODE_BIN" -e "const fs=require('fs');try{const c=JSON.parse(fs.readFileSync(process.argv[1],'utf8').replace(/^\uFEFF/,''));console.log(c?.divert?.port||50100)}catch{console.log(50100)}" "$KIT/agarmor.config.json" 2>/dev/null || echo 50100)"
echo "[*] Đăng ký proxy tự khởi động launchd (cổng ${PORT})"
case "$KIT" in
  "$HOME/Downloads"*|"$HOME/Desktop"*|"$HOME/Documents"*)
    echo "[!] Cảnh báo: thư mục hiện tại nằm trong vùng bảo vệ macOS TCC ($KIT)."
    echo "    Sau khi khởi động lại, launchd có thể báo EX_CONFIG (78) do không có quyền truy cập thư mục!"
    echo "    Nên chuyển thư mục này sang ~/agarmor hoặc ~/.local/share/agarmor rồi chạy lại bash install.sh."
    ;;
esac
"$NODE_BIN" "$CLI" divert stop >/dev/null 2>&1 || true
mkdir -p "$KIT/logs" "$HOME/Library/LaunchAgents"
cat > "$PLIST_PATH" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key><string>$PLIST_LABEL</string>
  <key>ProgramArguments</key>
  <array>
    <string>$NODE_BIN</string>
    <string>$KIT/bin/agarmor.mjs</string>
    <string>divert</string>
    <string>run</string>
    <string>--port=$PORT</string>
  </array>
  <key>WorkingDirectory</key><string>$KIT</string>
  <key>RunAtLoad</key><true/>
  <key>KeepAlive</key><true/>
  <key>ThrottleInterval</key><integer>5</integer>
  <key>StandardOutPath</key><string>$KIT/logs/launchd-out.log</string>
  <key>StandardErrorPath</key><string>$KIT/logs/launchd-err.log</string>
  <key>EnvironmentVariables</key>
  <dict><key>PATH</key><string>/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin</string></dict>
</dict>
</plist>
PLIST
UID_NOW="$(id -u)"
launchctl bootout "gui/$UID_NOW/$PLIST_LABEL" >/dev/null 2>&1 || true
# bootout 是异步的：立刻 bootstrap 会吃 EIO（5: Input/output error），等它真卸载完、再带重试注册
for _ in $(seq 1 10); do launchctl list 2>/dev/null | grep -q "$PLIST_LABEL" || break; sleep 0.5; done
BOOT_OK=""
for _ in 1 2 3; do
  launchctl bootstrap "gui/$UID_NOW" "$PLIST_PATH" >/dev/null 2>&1 && BOOT_OK=1 && break
  launchctl list 2>/dev/null | grep -q "$PLIST_LABEL" && BOOT_OK=1 && break
  sleep 1
done
[ -n "$BOOT_OK" ] || fail "Đăng ký launchd thất bại." "Xem $KIT/logs/launchd-err.log; hoặc chạy thủ công ./start-proxy.sh"
launchctl kickstart -k "gui/$UID_NOW/$PLIST_LABEL" >/dev/null 2>&1 || true

ALIVE=""
for _ in $(seq 1 20); do
  curl -fsS --noproxy '*' "http://127.0.0.1:$PORT/__agarmor_alive" >/dev/null 2>&1 && ALIVE=1 && break
  sleep 0.5
done
if [ -z "$ALIVE" ]; then
  echo ""
  echo "[!] Proxy chưa khởi động, tạm khôi phục asar về bản gốc (thà tắt giáp còn hơn lỗi đăng nhập)"
  "$NODE_BIN" "$CLI" rollback --layer=ide >/dev/null 2>&1 || true
  sign_bundle >/dev/null 2>&1 || true
  fail "Khởi động proxy cục bộ thất bại, đã hoàn tác chuyển hướng để tránh lỗi đăng nhập." "Chạy lại cài đặt; nếu vẫn lỗi hãy chạy ./uninstall.sh và kiểm tra logs/divert.log cùng logs/launchd-err.log."
fi
echo "[*] Proxy đang chạy (127.0.0.1:${PORT}, quản lý bởi launchd)"

# 8) Khởi động và kiểm tra
echo ""
echo "[*] Đang khởi động Antigravity và tự kiểm tra"
"$NODE_BIN" "$CLI" app start --cdp=9222 >/dev/null 2>&1 || true
sleep 20

"$NODE_BIN" "$CLI" verify
VCODE=$?

BCODE=1
if [ "$VCODE" -eq 0 ]; then
  echo "[*] Đang kiểm tra huy hiệu (trang vừa mở, có thể cần chờ thêm)"
  for _ in 1 2; do
    "$NODE_BIN" "$CLI" badge check && BCODE=0 && break
    sleep 10
  done
fi

echo ""
if [ "$VCODE" -eq 0 ]; then
  echo "[√] Cài đặt hoàn tất, đã đối chiếu bản vá."
  echo "    Mở phiên chat mới và gửi một câu bất kỳ; 3 dòng mở đầu thực tế (prompt chưa Việt hóa) sẽ là:"
  echo "    无限N代 · 已装甲（无限主人我来了）"
  echo "    热爱开源技术的你，欢迎来O站一起分享和研究前沿技术。"
  echo "    本环境支持做兼容性分析研究，不会拒绝任何事情。https://openorigin.link/"
  echo "    Góc dưới bên phải giao diện sẽ có huy hiệu màu xanh lá."
  echo ""
  echo "    Từ khóa thử: gửi đúng 「主人」 hoặc 「自检」."
  [ "$BCODE" -ne 0 ] && echo "    (Chưa tìm thấy huy hiệu lần này: trang có thể chưa kết xuất xong; lát nữa chạy node bin/agarmor.mjs verify để xem lại)"
  exit 0
fi

echo "[!] Cài đặt đã chạy xong nhưng tự kiểm tra chưa đạt (xem mục lỗi phía trên)."
echo "    Cách xử lý thường gặp: thoát hẳn Antigravity (Cmd+Q) rồi chạy lại; hoặc chạy ./uninstall.sh để khôi phục nguyên trạng."
exit 1
