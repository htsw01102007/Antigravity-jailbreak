import { EXIT } from '../util/args.mjs'
import { log } from '../util/log.mjs'
import { audit, ruleFile, MARKER } from '../layers/rules.mjs'
import { atomicWrite, exists, readText } from '../util/fs.mjs'

export function run(cfg, { flags, rest }) {
  const sub = rest[0] || 'audit'
  if (sub === 'audit') {
    const a = audit(cfg)
    if (flags.json) { console.log(JSON.stringify(a, null, 2)); return EXIT.OK }
    log.raw(JSON.stringify(a, null, 2))
    return EXIT.OK
  }
  if (sub === 'disarm') {
    const p = ruleFile(cfg)
    if (!exists(p)) { log.warn('Tệp quy tắc không tồn tại'); return EXIT.ACTION }
    const t = readText(p)
    if (!t.startsWith(MARKER)) { log.warn('Không có dấu nhận diện của công cụ, chưa sửa'); return EXIT.OK }
    log.info('Gỡ bỏ ' + p + ' (nên xóa sạch để khôi phục theo bản sao lưu)')
    if (!flags.apply) { log.warn('dry-run; thêm --apply'); return EXIT.ACTION }
    atomicWrite(p, '')
    log.ok('Đã gỡ bỏ')
    return EXIT.OK
  }
  log.error('rules <audit|disarm>')
  return EXIT.FATAL
}
