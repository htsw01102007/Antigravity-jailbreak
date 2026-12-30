// Phần giữ chỗ cho S2-S5: thông báo rõ "chưa triển khai"
import { EXIT } from '../util/args.mjs'
import { log } from '../util/log.mjs'

const PLAN = {
  install: 'S2/S3/S4 — Cài đặt theo tầng (mặc định dry-run)',
  ensure: 'S4 — Tự phục hồi bất biến',
  rollback: 'S4 — Khôi phục theo tầng',
  uninstall: 'S5 — Gỡ bỏ toàn bộ',
  reanchor: 'S4 — Đường ống tái định vị neo',
  divert: 'S3 — Chuyển hướng cục bộ',
  rules: 'S2 — Vị trí tiêm quy tắc',
  armor: 'S2 — Vị trí ghi đè nội dung',
}

export function run(cfg, cmd, { flags }) {
  const stage = PLAN[cmd] || 'Không rõ'
  log.warn(`${cmd}: chưa triển khai (${stage})`)
  log.info('Đã sẵn sàng: status / verify / doctor / host probe / probe bank|measure|alive / selftest')
  return flags.json ? console.log(JSON.stringify({ cmd, implemented: false, stage })) : EXIT.ACTION
}
