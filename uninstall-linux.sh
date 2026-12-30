#!/usr/bin/env bash
# Vô Hạn N Đại - Phản Trọng Lực · Gỡ cài đặt Linux (hỗ trợ khôi phục cả agy CLI và bản desktop)
set -u

KIT="$(cd "$(dirname "$0")" && pwd)"
CLI="$KIT/bin/agarmor.mjs"
SERVICE_NAME="agarmor-divert.service"
SERVICE_PATH="$HOME/.config/systemd/user/$SERVICE_NAME"
PID_FILE="$KIT/state/linux-divert.pid"

NODE_BIN="$(command -v node || true)"
[ -n "$NODE_BIN" ] || { echo "[×] Không tìm thấy node, không thể gỡ cài đặt."; exit 1; }

echo "[*] Đang thoát Antigravity đang chạy (nếu có)"
pkill -x antigravity >/dev/null 2>&1 || true
pkill -x Antigravity >/dev/null 2>&1 || true
pkill -x language_server >/dev/null 2>&1 || true
sleep 1

echo "[*] Đang dừng proxy nền và gỡ tự khởi động"
if command -v systemctl >/dev/null 2>&1 && systemctl --user status >/dev/null 2>&1; then
  systemctl --user disable --now "$SERVICE_NAME" >/dev/null 2>&1 || true
  rm -f "$SERVICE_PATH"
  systemctl --user daemon-reload >/dev/null 2>&1 || true
fi
if [ -f "$PID_FILE" ]; then
  OLD_PID="$(cat "$PID_FILE" 2>/dev/null || true)"
  [ -n "$OLD_PID" ] && kill "$OLD_PID" >/dev/null 2>&1 || true
  rm -f "$PID_FILE"
fi
pkill -f "agarmor\.mjs divert run" >/dev/null 2>&1 || true

echo "[*] Đang khôi phục từng tầng"
"$NODE_BIN" "$CLI" rollback --layer=cli >/dev/null 2>&1 || true
"$NODE_BIN" "$CLI" rollback --layer=rules >/dev/null 2>&1 || true
"$NODE_BIN" "$CLI" rollback --layer=agent >/dev/null 2>&1 || true
"$NODE_BIN" "$CLI" rollback --layer=hooks >/dev/null 2>&1 || true
"$NODE_BIN" "$CLI" rollback --layer=baseline >/dev/null 2>&1 || true
if "$NODE_BIN" "$CLI" host probe >/dev/null 2>&1; then
  "$NODE_BIN" "$CLI" rollback --layer=binary >/dev/null 2>&1 || true
  "$NODE_BIN" "$CLI" rollback --layer=ide >/dev/null 2>&1 || true
  "$NODE_BIN" "$CLI" update unfreeze --apply >/dev/null 2>&1 || true
fi
rm -f "$KIT/state/applied.json" "$KIT/state/stamp.json" "$KIT/state/stamp/applied.json" >/dev/null 2>&1 || true

echo ""
echo "[√] Phía Linux đã được khôi phục nguyên trạng. Vui lòng mở terminal mới để xóa biến môi trường shell."
