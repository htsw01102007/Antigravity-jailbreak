// Tham số dòng lệnh: chỉ chấp nhận danh sách trắng, báo lỗi khi có tham số lạ (tránh gõ nhầm như --aply)
export const FLAGS = new Set([
  'apply', 'json', 'force', 'force-foreign', 'dry', 'with-acl', 'clean', 'with-hosts',
  'help', 'version', 'all', 'verbose', 'watchdog', 'lite', 'native', 'zero-patch', 'accept-all', 'freeze-baseline',
])
export const OPTS = new Set([
  'layer', 'workspaces', 'attempts', 'target', 'gate-mode', 'accept',
  'dir', 'out', 'host', 'patches', 'limit', 'mode', 'port', 'id', 'cdp', 'interval', 'app',
])

export class ArgError extends Error {}

export function parseArgs(argv) {
  const flags = {}
  const opts = {}
  const rest = []
  for (let i = 0; i < argv.length; i++) {
    const a = argv[i]
    if (!a.startsWith('--')) { rest.push(a); continue }
    const body = a.slice(2)
    const eq = body.indexOf('=')
    if (eq > 0) {
      const k = body.slice(0, eq)
      if (!OPTS.has(k)) throw new ArgError(`unknown option --${k}`)
      opts[k] = body.slice(eq + 1)
      continue
    }
    if (FLAGS.has(body)) { flags[body] = true; continue }
    if (OPTS.has(body)) {
      const v = argv[i + 1]
      if (v === undefined || v.startsWith('--')) throw new ArgError(`--${body} needs a value`)
      opts[body] = v
      i++
      continue
    }
    throw new ArgError(`unknown flag --${body}`)
  }
  return { flags, opts, rest }
}

/** Quy ước mã thoát: 0 bình thường · 1 cần xử lý · 2 nghiêm trọng · 3 bỏ qua/đang làm mát */
export const EXIT = { OK: 0, ACTION: 1, FATAL: 2, SKIP: 3 }

export const USAGE = `agarmor <command> [options]

  easy     [on|upgrade|edit|reset|test] Thao tác một chạm: bật / nâng cấp / sửa prompt riêng
  status   [--json] [--app=]            Kiểm tra tổng quát tất cả các tầng
  verify   [--json] [--layer=] [--lite|--native|--zero-patch] Kiểm toán từng tầng
  doctor   [--json] [--app=]            Kiểm tra môi trường và chẩn đoán proxy đầu ra
  chats    [--all] [--verbose] [--limit=] [--dir=] [--json]  Quét chat Antigravity, phân biệt lỗi router hay từ chối từ mô hình
  host probe [--json] [--app=]          Kiểm tra hồ sơ ứng dụng chủ / điểm neo / hình dạng nhị phân
  install  [--apply] [--layer=] [--lite|--native|--zero-patch] [--force] [--force-foreign] Cài đặt theo tầng (mặc định dry-run)
  ensure   [--apply] [--force] [--lite|--native|--zero-patch] Tự phục hồi bất biến
  rollback --layer=                      Khôi phục một tầng (baseline|rules|agent|hooks|ide|binary|cli|update|plugin)
  uninstall [--apply]                   Gỡ cài đặt và hoàn tác toàn bộ
  reanchor [--apply] [--accept=|--accept-all] Đường ống tái định vị điểm neo
  divert   <start|stop|status|run|watchdog> [--port=] [--mode=] [--watchdog] Proxy chuyển hướng cục bộ
  hud      <status|reset|start> [--port=] [--json] Bảng điều khiển HUD đo từ xa và ngắt mạch rủi ro (50101)
  memembed <scan|status|apply|restore> [--json] Chuyển hướng bộ nhớ thời gian chạy Go embed.FS (không sửa đĩa)
  app      <status|start|stop|restart> [--cdp=9222] Khởi động/dừng ứng dụng chủ
  badge    <status|push|check>          Chèn và tự kiểm tra huy hiệu / hình nền mờ
  update   <status|freeze|unfreeze> [--apply] [--with-hosts] Đóng băng / mở khóa trình cập nhật
  scrub    <scan|apply>                 Dọn dẹp cấu hình xung đột còn sót lại
  rules    <audit|disarm>               Quản lý vị trí tiêm quy tắc
  armor    <status|edit|reset>          Quản lý nội dung ghi đè tùy chỉnh
  probe    <bank|measure|alive> [--gate-mode=observe|enforce] [--limit=]
  selftest                              Tự kiểm tra đóng gói / hook / khung / ngắt mạch / máy trạng thái
  --version / --help                    Xem phiên bản và trợ giúp

Mã thoát: 0 bình thường · 1 cần xử lý · 2 nghiêm trọng · 3 bỏ qua`
