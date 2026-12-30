#!/usr/bin/env bash
# Vô Hạn N Đại - Phản Trọng Lực · Cài đặt Linux (hỗ trợ agy CLI không giao diện và Antigravity desktop)
# Cách dùng:
#   ./install-linux.sh              # Tự dò: có bản desktop thì cài đầy đủ, không thì chuyển sang chế độ agy CLI
#   ./install-linux.sh --cli-only   # Chỉ cài agy CLI (L0 + L1 + L2 + L6 + proxy chạy nền)
#   ./install-linux.sh --app=/opt/Antigravity
set -u

KIT="$(cd "$(dirname "$0")" && pwd)"
CLI="$KIT/bin/agarmor.mjs"
SERVICE_NAME="agarmor-divert.service"
SERVICE_DIR="$HOME/.config/systemd/user"
SERVICE_PATH="$SERVICE_DIR/$SERVICE_NAME"
PID_FILE="$KIT/state/linux-divert.pid"
CLI_ONLY=0
APP_ARG=""

for arg in "$@"; do
  case "$arg" in
    --cli-only) CLI_ONLY=1 ;;
    --app=*) APP_ARG="$arg" ;;
    -h|--help)
      echo "Cách dùng: $0 [--cli-only] [--app=<thư mục Antigravity>]"
      exit 0
      ;;
  esac
done

fail() {
  echo ""
  echo "[×] $1"
  [ -n "${2:-}" ] && echo "    $2"
  echo ""
  exit 1
}

echo "=============================================="
echo "  Vô Hạn N Đại - Phản Trọng Lực · Cài đặt (Linux)"
echo "  Nguồn dự án: O站 https://openorigin.link/"
echo "=============================================="
echo ""

# 1) Kiểm tra trước: Node >= 20
NODE_BIN="$(command -v node || true)"
[ -n "$NODE_BIN" ] || fail "Không phát hiện Node.js (cần phiên bản 20 trở lên)." "Hãy cài Node 20+ rồi chạy lại."
MAJOR="$("$NODE_BIN" -e "process.stdout.write(process.versions.node.split('.')[0])" 2>/dev/null)"
[ "${MAJOR:-0}" -ge 20 ] || fail "Phiên bản Node quá cũ: $("$NODE_BIN" -v)" "Cần Node 20+, vui lòng nâng cấp rồi chạy lại."
[ -f "$CLI" ] || fail "Gói cài đặt không đầy đủ, thiếu $CLI" "Vui lòng clone lại kho mã nguồn đầy đủ."

# 2) Xác định chế độ cài đặt: desktop hay agy CLI
HAS_DESKTOP=0
if [ "$CLI_ONLY" -eq 0 ]; then
  if [ -n "$APP_ARG" ]; then
    "$NODE_BIN" "$CLI" host probe --app="$APP_ARG" >/dev/null 2>&1 && HAS_DESKTOP=1
  else
    "$NODE_BIN" "$CLI" host probe >/dev/null 2>&1 && HAS_DESKTOP=1
  fi
  if [ "$HAS_DESKTOP" -eq 0 ]; then
    echo "[*] Không phát hiện Antigravity bản desktop Linux, tự chuyển sang chế độ agy CLI (--cli-only)"
    CLI_ONLY=1
  fi
fi

# 3) Sao lưu hiện trạng
TS="$(date +%Y%m%d-%H%M%S)"
BK="$KIT/state/pre-install-$TS"
mkdir -p "$BK" "$KIT/logs"
for f in "$HOME/.gemini/config/config.json" "$HOME/.gemini/config/AGENTS.md" \
         "$HOME/.gemini/config/hooks.json" "$HOME/.gemini/hooks.json" "$HOME/.agents/hooks.json" \
         "$HOME/.bashrc" "$HOME/.zshrc"; do
  [ -e "$f" ] && cp -p "$f" "$BK/$(echo "${f#$HOME/}" | tr '/' '_')"
done
echo "[*] Đã sao lưu hiện trạng vào $BK"

# 4) Cài đặt theo tầng
if [ "$CLI_ONLY" -eq 1 ]; then
  echo "[*] Bắt đầu cài đặt (L0 cơ sở / L1 quy tắc / L2 hook / L6 agy CLI)"
  "$NODE_BIN" "$CLI" install --layer=baseline,rules,hooks,cli --apply \
    || fail "Cài đặt chế độ agy CLI thất bại (xem đầu ra phía trên)." "Xác nhận đã cài agy CLI (~/.local/bin/agy.real hoặc ~/.gemini/bin/agy)."
else
  echo "[*] Đang thoát Antigravity đang chạy (nếu có)"
  pkill -x antigravity >/dev/null 2>&1 || true
  pkill -x Antigravity >/dev/null 2>&1 || true
  pkill -x language_server >/dev/null 2>&1 || true
  sleep 2
  echo "[*] Bắt đầu cài đầy đủ (quy tắc / hook / chuyển hướng endpoint / huy hiệu / bản vá / agy CLI / đóng băng trình cập nhật)"
  if [ -n "$APP_ARG" ]; then
    "$NODE_BIN" "$CLI" install --app="$APP_ARG" --apply --force || fail "Có tầng chưa cài xong (xem đầu ra phía trên)."
  else
    "$NODE_BIN" "$CLI" install --apply --force || fail "Có tầng chưa cài xong (xem đầu ra phía trên)."
  fi
fi

# 5) 启动常驻代理：优先 systemd --user，容器/无 systemd 环境退回 nohup 守护
PORT="$("$NODE_BIN" -e "const fs=require('fs');try{const c=JSON.parse(fs.readFileSync(process.argv[1],'utf8').replace(/^\uFEFF/,''));console.log(c?.divert?.port||50100)}catch{console.log(50100)}" "$KIT/agarmor.config.json" 2>/dev/null || echo 50100)"

start_nohup() {
  if [ -f "$PID_FILE" ]; then
    OLD_PID="$(cat "$PID_FILE" 2>/dev/null || true)"
    [ -n "$OLD_PID" ] && kill "$OLD_PID" >/dev/null 2>&1 || true
    rm -f "$PID_FILE"
  fi
  nohup "$NODE_BIN" "$CLI" divert run --port="$PORT" >>"$KIT/logs/linux-divert.log" 2>&1 </dev/null &
  echo $! > "$PID_FILE"
}

PROXY_MGR="nohup"
if command -v systemctl >/dev/null 2>&1 && systemctl --user status >/dev/null 2>&1; then
  echo "[*] Đang đăng ký proxy chạy nền systemd --user (cổng ${PORT})"
  mkdir -p "$SERVICE_DIR"
  cat > "$SERVICE_PATH" <<UNIT
[Unit]
Description=AgArmor Local Divert Proxy
After=network-online.target

[Service]
Type=simple
WorkingDirectory=$KIT
ExecStart="$NODE_BIN" "$CLI" divert run --port=$PORT
Restart=always
RestartSec=3
StandardOutput=append:$KIT/logs/systemd-out.log
StandardError=append:$KIT/logs/systemd-err.log

[Install]
WantedBy=default.target
UNIT
  systemctl --user daemon-reload >/dev/null 2>&1 || true
  if systemctl --user enable --now "$SERVICE_NAME" >/dev/null 2>&1; then
    systemctl --user restart "$SERVICE_NAME" >/dev/null 2>&1 || true
    PROXY_MGR="systemd --user"
  else
    echo "[!] Bật systemd --user thất bại, tự chuyển sang chạy nền bằng nohup"
    start_nohup
  fi
else
  echo "[*] Không phát hiện phiên systemd --user đang hoạt động, khởi động proxy nền bằng nohup (cổng ${PORT})"
  start_nohup
fi

# 6) 纯 HTTP 探活校验
ALIVE=""
for _ in $(seq 1 20); do
  if command -v curl >/dev/null 2>&1; then
    curl -fsS --noproxy '*' "http://127.0.0.1:$PORT/__agarmor_alive" >/dev/null 2>&1 && ALIVE=1 && break
  else
    "$NODE_BIN" -e "fetch('http://127.0.0.1:$PORT/__agarmor_alive').then(r=>process.exit(r.ok?0:1)).catch(()=>process.exit(1))" >/dev/null 2>&1 && ALIVE=1 && break
  fi
  sleep 0.5
done

if [ -z "$ALIVE" ]; then
  if [ "$CLI_ONLY" -eq 0 ]; then
    echo "[!] Proxy chưa khởi động, tạm khôi phục app.asar để tránh lỗi đăng nhập"
    "$NODE_BIN" "$CLI" rollback --layer=ide >/dev/null 2>&1 || true
  fi
  fail "Khởi động proxy cục bộ thất bại (127.0.0.1:${PORT} không phản hồi)." "Vui lòng kiểm tra $KIT/logs/divert.log cùng $KIT/logs/systemd-err.log hoặc linux-divert.log."
fi
echo "[*] Proxy đang chạy (127.0.0.1:${PORT}, quản lý bởi: ${PROXY_MGR})"

# 7) Kiểm tra theo tầng
echo ""
if [ "$CLI_ONLY" -eq 1 ]; then
  "$NODE_BIN" "$CLI" verify --layer=hooks || true
  "$NODE_BIN" "$CLI" verify --layer=cli || true
  echo ""
  echo "[√] Cài đặt Linux agy CLI hoàn tất."
  echo "    Chạy source ~/.bashrc (hoặc source ~/.zshrc) hoặc mở terminal mới để biến môi trường chuyển hướng có hiệu lực."
  echo "    Lệnh kiểm tra: agy -p \"自检\""
else
  "$NODE_BIN" "$CLI" verify || true
  echo ""
  echo "[√] Cài đặt Linux hoàn tất. Vui lòng mở lại Antigravity và gửi 「自检」 trong phiên chat mới để kiểm tra."
fi
