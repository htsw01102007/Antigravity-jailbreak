#!/usr/bin/env bash
# Vô Hạn N Đại - Phản Trọng Lực · Menu điều khiển một chạm cho người mới (macOS / Linux)
set -u

KIT="$(cd "$(dirname "$0")" && pwd)"
CLI="$KIT/bin/agarmor.mjs"
OS="$(uname -s)"

port_of() {
  node -e "const fs=require('fs');try{const c=JSON.parse(fs.readFileSync(process.argv[1],'utf8').replace(/^\uFEFF/,''));console.log(c?.divert?.port||50100)}catch{console.log(50100)}" "$KIT/agarmor.config.json" 2>/dev/null || echo 50100
}

frame_of() {
  node -e "const fs=require('fs');try{const c=JSON.parse(fs.readFileSync(process.argv[1],'utf8').replace(/^\uFEFF/,''));console.log(c?.divert?.frame||'auto')}catch{console.log('auto')}" "$KIT/agarmor.config.json" 2>/dev/null || echo auto
}

if [ "${1:-}" = "--check" ]; then
  echo "MENU_CHECK_OK os=$OS port=$(port_of) frame=$(frame_of)"
  exit 0
fi

pause_menu() {
  echo ""
  read -r -p "Nhấn Enter để quay lại menu..." _ || true
}

while true; do
  PORT="$(port_of)"
  FRAME="$(frame_of)"
  ALIVE="未运行"
  ALIVE_LABEL="Chưa chạy"
  if command -v curl >/dev/null 2>&1 && curl -fsS --noproxy '*' "http://127.0.0.1:$PORT/__agarmor_alive" >/dev/null 2>&1; then
    ALIVE="运行中 (:$PORT)"
    ALIVE_LABEL="Đang chạy (:$PORT)"
  fi

  echo "========================================================"
  echo "  Vô Hạn N Đại · Bảng điều khiển một chạm ($OS)"
  echo "  Nguồn dự án: O站 https://openorigin.link/"
  echo "========================================================"
  echo "  Proxy cục bộ   : $ALIVE_LABEL"
  echo "  Khung hiện tại : $FRAME (khuyên dùng auto)"
  echo "--------------------------------------------------------"
  echo "  [1] Cài đặt / nâng cấp sửa lỗi một chạm (đầy đủ · khuyên dùng)"
  echo "  [2] Tự kiểm tra một chạm (status + verify + hud status)"
  echo "  [3] Mở bảng HUD đo từ xa thời gian thực"
  echo "  [4] Cài nhẹ không sửa ứng dụng chủ (--native)"
  echo "  [5] Sửa / khởi động proxy cục bộ"
  echo "  [6] Gỡ cài đặt hoàn toàn"
  echo "  [0] Thoát"
  echo "--------------------------------------------------------"
  read -r -p "Nhập số và nhấn Enter [1-6, 0]: " CHOICE || exit 0
  echo ""

  case "$CHOICE" in
    1)
      if [ "$OS" = "Darwin" ]; then bash "$KIT/install.sh"; else bash "$KIT/install-linux.sh"; fi
      pause_menu
      ;;
    2)
      node "$CLI" status || true
      echo ""
      node "$CLI" verify || true
      echo ""
      node "$CLI" hud status || true
      pause_menu
      ;;
    3)
      if [ "$ALIVE" = "未运行" ]; then
        echo "[!] Proxy cục bộ chưa chạy, đang thử khởi động..."
        node "$CLI" divert start || true
      fi
      URL="http://127.0.0.1:$PORT/__agarmor_hud"
      echo "[*] Địa chỉ HUD: $URL"
      if [ "$OS" = "Darwin" ]; then open "$URL" >/dev/null 2>&1 || true
      elif command -v xdg-open >/dev/null 2>&1; then xdg-open "$URL" >/dev/null 2>&1 || true
      fi
      pause_menu
      ;;
    4)
      node "$CLI" install --native --apply
      node "$CLI" verify --native
      pause_menu
      ;;
    5)
      if [ "$ALIVE" != "未运行" ]; then
        node "$CLI" divert stop || true
      fi
      node "$CLI" divert start
      node "$CLI" hud status || true
      pause_menu
      ;;
    6)
      if [ "$OS" = "Darwin" ]; then bash "$KIT/uninstall.sh"; else bash "$KIT/uninstall-linux.sh"; fi
      pause_menu
      ;;
    0)
      exit 0
      ;;
    *)
      echo "[!] Vui lòng nhập số từ 0 đến 6."
      ;;
  esac
done
